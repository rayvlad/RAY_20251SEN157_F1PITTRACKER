/*
 * hotel_logic.c - business rules, billing, reports and file storage.
 * No GUI code here, so every rule can be tested without opening a window.
 */
#include "hotel.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <time.h>
#include <stdarg.h>
#include <math.h>
#include <errno.h>
#include <sys/stat.h>
#ifdef _WIN32
#include <direct.h>
#define MKDIR(p) _mkdir(p)
#else
#define MKDIR(p) mkdir((p), 0755)
#endif

/* ------------------------------------------------------------------ */
/* Global database                                                     */
/* ------------------------------------------------------------------ */
Room         g_rooms[MAX_ROOMS];     int g_room_count  = 0;
Guest        g_guests[MAX_GUESTS];   int g_guest_count = 0;
Reservation  g_res[MAX_RES];         int g_res_count   = 0;
HistoryEntry g_hist[MAX_HISTORY];    int g_hist_count  = 0;

static int  next_res_id = FIRST_RES_ID;
static char data_dir[400] = "hotel_data";
static char errbuf[256];

/* ------------------------------------------------------------------ */
/* Small helpers                                                       */
/* ------------------------------------------------------------------ */
static const char *fail(const char *fmt, ...)
{
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(errbuf, sizeof errbuf, fmt, ap);
    va_end(ap);
    return errbuf;
}

/* copy s into out without leading/trailing blanks; '|' and newlines are
   replaced by a space because they are used by the data files */
static void clean_copy(const char *s, char *out, size_t n)
{
    size_t len, i;
    while (isspace((unsigned char)*s)) s++;
    len = strlen(s);
    while (len > 0 && isspace((unsigned char)s[len - 1])) len--;
    if (len >= n) len = n - 1;
    memcpy(out, s, len);
    out[len] = '\0';
    for (i = 0; i < len; i++)
        if (out[i] == '|' || out[i] == '\n' || out[i] == '\r') out[i] = ' ';
}

static int parse_long(const char *s, long *out)
{
    char t[64], *end;
    long v;
    clean_copy(s, t, sizeof t);
    if (!*t) return 0;
    errno = 0;
    v = strtol(t, &end, 10);
    if (*end || errno) return 0;
    *out = v;
    return 1;
}

/* empty text is accepted as 0 when allow_empty is set */
static int parse_money(const char *s, double *out, int allow_empty)
{
    char t[64], *end;
    double v;
    clean_copy(s, t, sizeof t);
    if (!*t) { if (allow_empty) { *out = 0; return 1; } return 0; }
    errno = 0;
    v = strtod(t, &end);
    if (*end || errno || !isfinite(v)) return 0;
    *out = v;
    return 1;
}

static int ieq(const char *a, const char *b)
{
    while (*a && *b) {
        if (tolower((unsigned char)*a) != tolower((unsigned char)*b)) return 0;
        a++; b++;
    }
    return *a == *b;
}

const char *room_type_name(RoomType t)
{
    static const char *n[] = { "Single", "Double", "Suite" };
    return (t >= 0 && t < ROOM_TYPE_COUNT) ? n[t] : "?";
}
const char *room_status_name(RoomStatus s)
{
    static const char *n[] = { "Available", "Reserved", "Occupied", "Under Maintenance" };
    return (s >= 0 && s <= ST_MAINTENANCE) ? n[s] : "?";
}
const char *res_state_name(ResState s)
{
    static const char *n[] = { "Reserved", "Checked In", "Completed", "Cancelled" };
    return (s >= 0 && s <= RES_CANCELLED) ? n[s] : "?";
}

void today_str(char out[11])
{
    time_t t = time(NULL);
    strftime(out, 11, "%Y-%m-%d", localtime(&t));
}

int is_valid_date(const char *s)
{
    char t[16];
    int y, m, d, i, dim;
    static const int days[] = { 31,28,31,30,31,30,31,31,30,31,30,31 };
    clean_copy(s, t, sizeof t);
    if (strlen(t) != 10 || t[4] != '-' || t[7] != '-') return 0;
    for (i = 0; i < 10; i++)
        if (i != 4 && i != 7 && !isdigit((unsigned char)t[i])) return 0;
    y = atoi(t); m = atoi(t + 5); d = atoi(t + 8);
    if (y < 1900 || y > 2200 || m < 1 || m > 12) return 0;
    dim = days[m - 1];
    if (m == 2 && ((y % 4 == 0 && y % 100 != 0) || y % 400 == 0)) dim = 29;
    return d >= 1 && d <= dim;
}

Room *find_room(int number)
{
    int i;
    for (i = 0; i < g_room_count; i++)
        if (g_rooms[i].number == number) return &g_rooms[i];
    return NULL;
}
Guest *find_guest(const char *id)
{
    int i;
    for (i = 0; i < g_guest_count; i++)
        if (strcmp(g_guests[i].id, id) == 0) return &g_guests[i];
    return NULL;
}
Reservation *find_res(int id)
{
    int i;
    for (i = 0; i < g_res_count; i++)
        if (g_res[i].id == id) return &g_res[i];
    return NULL;
}

/* ------------------------------------------------------------------ */
/* History                                                             */
/* ------------------------------------------------------------------ */
void history_add(const char *action, const char *guest_id, int room, const char *fmt, ...)
{
    HistoryEntry *h;
    va_list ap;
    time_t t = time(NULL);
    if (g_hist_count == MAX_HISTORY) {            /* drop the oldest entry */
        memmove(&g_hist[0], &g_hist[1], sizeof(HistoryEntry) * (MAX_HISTORY - 1));
        g_hist_count--;
    }
    h = &g_hist[g_hist_count++];
    strftime(h->stamp, sizeof h->stamp, "%Y-%m-%d %H:%M:%S", localtime(&t));
    snprintf(h->action, sizeof h->action, "%s", action);
    clean_copy(guest_id && *guest_id ? guest_id : "-", h->guest_id, sizeof h->guest_id);
    h->room = room;
    va_start(ap, fmt);
    vsnprintf(h->detail, sizeof h->detail, fmt, ap);
    va_end(ap);
    { char *q; for (q = h->detail; *q; q++) if (*q == '|' || *q == '\n' || *q == '\r') *q = ' '; }
}

/* ------------------------------------------------------------------ */
/* 1. Add room                                                         */
/* ------------------------------------------------------------------ */
const char *op_add_room(const char *num, const char *type, const char *price, const char *floor)
{
    long number, fl;
    double p;
    RoomType t;
    char tt[32];
    Room *r;

    if (!parse_long(num, &number) || number <= 0)
        return fail("Room number must be a positive whole number.");
    if (find_room((int)number))
        return fail("Room %ld already exists. Room numbers must be unique.", number);
    clean_copy(type, tt, sizeof tt);
    if      (ieq(tt, "Single")) t = ROOM_SINGLE;
    else if (ieq(tt, "Double")) t = ROOM_DOUBLE;
    else if (ieq(tt, "Suite"))  t = ROOM_SUITE;
    else return fail("Room type must be Single, Double or Suite.");
    if (!parse_money(price, &p, 0) || p <= 0)
        return fail("Price per night must be a number greater than 0.");
    if (!parse_long(floor, &fl) || fl < 0)
        return fail("Floor number must be a whole number of 0 or more.");
    if (g_room_count >= MAX_ROOMS)
        return fail("The room list is full (%d rooms).", MAX_ROOMS);

    r = &g_rooms[g_room_count++];
    r->number = (int)number; r->type = t; r->price = p;
    r->floor = (int)fl;      r->status = ST_AVAILABLE;
    history_add("ADD_ROOM", "-", r->number, "%s room on floor %d at %.2f per night",
                room_type_name(t), r->floor, p);
    return NULL;
}

/* ------------------------------------------------------------------ */
/* 3. Register guest                                                   */
/* ------------------------------------------------------------------ */
const char *op_register_guest(const char *id, const char *name, const char *phone,
                              const char *national_id, const char *email)
{
    char i[256], n[256], p[256], nid[256], em[256];
    const char *c;
    Guest *g;

    clean_copy(id, i, sizeof i);       clean_copy(name, n, sizeof n);
    clean_copy(phone, p, sizeof p);    clean_copy(national_id, nid, sizeof nid);
    clean_copy(email, em, sizeof em);

    if (!*i)  return fail("Guest ID cannot be empty.");
    if (strlen(i) >= ID_LEN) return fail("Guest ID is too long (max %d characters).", ID_LEN - 1);
    if (find_guest(i)) return fail("Guest ID '%s' is already registered.", i);
    if (!*n)  return fail("Guest name cannot be empty.");
    if (strlen(n) >= NAME_LEN) return fail("Name is too long (max %d characters).", NAME_LEN - 1);
    if (!*p)  return fail("Phone number cannot be empty.");
    for (c = p; *c; c++)
        if (!isdigit((unsigned char)*c)) return fail("Phone number must contain digits only.");
    if (strlen(p) >= PHONE_LEN) return fail("Phone number is too long (max %d digits).", PHONE_LEN - 1);
    if (strlen(nid) >= NATID_LEN) return fail("National ID / passport is too long.");
    if (*em && !strchr(em, '@')) return fail("Email address must contain '@'.");
    if (strlen(em) >= EMAIL_LEN) return fail("Email address is too long.");
    if (g_guest_count >= MAX_GUESTS) return fail("The guest list is full.");

    g = &g_guests[g_guest_count++];
    snprintf(g->id, sizeof g->id, "%s", i);
    snprintf(g->name, sizeof g->name, "%s", n);
    snprintf(g->phone, sizeof g->phone, "%s", p);
    snprintf(g->national_id, sizeof g->national_id, "%s", nid);
    snprintf(g->email, sizeof g->email, "%s", em);
    history_add("REGISTER_GUEST", g->id, 0, "Guest %s registered", g->name);
    return NULL;
}

/* ------------------------------------------------------------------ */
/* 4. Make reservation                                                 */
/* ------------------------------------------------------------------ */
const char *op_reserve(const char *guest_id, const char *room_s, const char *date_s,
                       const char *nights_s, int *res_id_out, double *amount_out)
{
    char gid[256], date[256];
    long rno, nights;
    Room *room;
    Reservation *r;

    clean_copy(guest_id, gid, sizeof gid);
    if (!*gid || !find_guest(gid))
        return fail("Guest ID '%s' is not registered. Register the guest first.", gid);
    if (!parse_long(room_s, &rno)) return fail("Room number must be a whole number.");
    room = find_room((int)rno);
    if (!room) return fail("Room %ld does not exist.", rno);
    clean_copy(date_s, date, sizeof date);
    if (!is_valid_date(date)) return fail("Check-in date must be a real date written as YYYY-MM-DD.");
    if (!parse_long(nights_s, &nights) || nights < MIN_NIGHTS || nights > MAX_NIGHTS)
        return fail("Number of nights must be a whole number from %d to %d.", MIN_NIGHTS, MAX_NIGHTS);
    if (room->status != ST_AVAILABLE)
        return fail("Room %d is not available (current status: %s).", room->number,
                    room_status_name(room->status));
    if (g_res_count >= MAX_RES) return fail("The reservation list is full.");

    r = &g_res[g_res_count++];
    memset(r, 0, sizeof *r);
    r->id = next_res_id++;
    snprintf(r->guest_id, sizeof r->guest_id, "%s", gid);
    r->room_number = room->number;
    r->room_type = room->type;
    r->price = room->price;
    snprintf(r->checkin, sizeof r->checkin, "%s", date);
    r->nights = (int)nights;
    r->expected = room->price * (double)nights;
    r->state = RES_RESERVED;
    room->status = ST_RESERVED;

    history_add("RESERVE", gid, room->number, "Reservation %d, check-in %s, %ld night(s), expected %.2f",
                r->id, date, nights, r->expected);
    if (res_id_out) *res_id_out = r->id;
    if (amount_out) *amount_out = r->expected;
    return NULL;
}

/* ------------------------------------------------------------------ */
/* 5. Check-in                                                         */
/* ------------------------------------------------------------------ */
static const char *get_res(const char *s, Reservation **out)
{
    long id;
    Reservation *r;
    if (!parse_long(s, &id)) return fail("Reservation ID must be a number (e.g. %d).", FIRST_RES_ID);
    r = find_res((int)id);
    if (!r) return fail("Reservation %ld does not exist.", id);
    *out = r;
    return NULL;
}

const char *op_check_in(const char *res_id)
{
    Reservation *r;
    Room *room;
    const char *e = get_res(res_id, &r);
    if (e) return e;
    if (r->state == RES_CHECKED_IN) return fail("Reservation %d is already checked in.", r->id);
    if (r->state == RES_COMPLETED)  return fail("Reservation %d has already been completed.", r->id);
    if (r->state == RES_CANCELLED)  return fail("Reservation %d was cancelled.", r->id);
    room = find_room(r->room_number);
    if (!room) return fail("Room %d no longer exists.", r->room_number);
    room->status = ST_OCCUPIED;
    r->state = RES_CHECKED_IN;
    history_add("CHECK_IN", r->guest_id, r->room_number, "Reservation %d checked in", r->id);
    return NULL;
}

/* ------------------------------------------------------------------ */
/* 6. Billing                                                          */
/* ------------------------------------------------------------------ */
void calc_bill(const Reservation *r, Bill *b)
{
    int n = r->nights_stayed > 0 ? r->nights_stayed : r->nights;
    b->room_charge  = r->price * n;
    b->extras       = r->room_service + r->laundry + r->minibar;
    b->subtotal     = b->room_charge + b->extras;
    b->discount_pct = r->discount_pct;
    b->discount_amt = b->subtotal * r->discount_pct / 100.0;
    b->taxable      = b->subtotal - b->discount_amt;
    b->vat          = b->taxable * VAT_RATE;
    b->total        = b->taxable + b->vat;
}

void format_bill(const Reservation *r, char *buf, size_t n)
{
    Bill b;
    Guest *g = find_guest(r->guest_id);
    int stay = r->nights_stayed > 0 ? r->nights_stayed : r->nights;
    size_t len = 0;
    const char *line = "------------------------------------------------\n";
    calc_bill(r, &b);

#define ADD(...) do { if (len < n) len += (size_t)snprintf(buf + len, n - len, __VA_ARGS__); } while (0)
    ADD("================================================\n");
    ADD("        HOTEL RESERVATION & MANAGEMENT\n");
    ADD("                 GUEST BILL\n");
    ADD("================================================\n");
    ADD("Reservation ID : %d\n", r->id);
    ADD("Guest          : %s - %s\n", r->guest_id, g ? g->name : "(unknown)");
    ADD("Room           : %d (%s)\n", r->room_number, room_type_name(r->room_type));
    ADD("Check-in date  : %s\n", r->checkin);
    ADD("Nights stayed  : %d\n", stay);
    ADD("Status         : %s\n", r->state == RES_COMPLETED ? "FINAL (checked out)" : "PROVISIONAL");
    ADD("%s", line);
    { char lbl[40]; snprintf(lbl, sizeof lbl, "Room (%d x %.2f)", stay, r->price);
      ADD("%-34s %12.2f\n", lbl, b.room_charge); }
    ADD("%-34s %12.2f\n", "Room service", r->room_service);
    ADD("%-34s %12.2f\n", "Laundry", r->laundry);
    ADD("%-34s %12.2f\n", "Minibar", r->minibar);
    ADD("%s", line);
    ADD("%-34s %12.2f\n", "Subtotal", b.subtotal);
    if (r->discount_pct > 0) {
        char lbl[40]; snprintf(lbl, sizeof lbl, "Discount (%.0f%%)", r->discount_pct);
        ADD("%-34s %12.2f\n", lbl, -b.discount_amt);
        ADD("%-34s %12.2f\n", "Amount after discount", b.taxable);
    }
    { char lbl[40]; snprintf(lbl, sizeof lbl, "VAT (%.0f%%)", VAT_RATE * 100);
      ADD("%-34s %12.2f\n", lbl, b.vat); }
    ADD("%s", line);
    ADD("%-34s %12.2f\n", "TOTAL DUE", b.total);
    ADD("================================================\n");
#undef ADD
}

const char *op_bill(const char *res_id, const char *nights_stayed, const char *room_service,
                    const char *laundry, const char *minibar, int finalize,
                    char *out, size_t out_size)
{
    Reservation *r, tmp;
    Room *room;
    long ns;
    double rs, ld, mb;
    const char *e = get_res(res_id, &r);
    if (e) return e;

    if (r->state == RES_CANCELLED) return fail("Reservation %d was cancelled; there is no bill.", r->id);
    if (r->state == RES_COMPLETED) {
        if (finalize) return fail("Reservation %d has already been checked out.", r->id);
        format_bill(r, out, out_size);           /* show the saved final bill */
        return NULL;
    }
    if (finalize && r->state != RES_CHECKED_IN)
        return fail("Reservation %d is not checked in yet. Check the guest in first.", r->id);

    /* validate everything before changing anything */
    ns = r->nights;
    { char t[64]; clean_copy(nights_stayed, t, sizeof t);
      if (*t && (!parse_long(t, &ns) || ns < 1 || ns > 365))
          return fail("Nights stayed must be a whole number from 1 to 365."); }
    if (!parse_money(room_service, &rs, 1) || rs < 0) return fail("Room service must be an amount of 0 or more.");
    if (!parse_money(laundry, &ld, 1) || ld < 0)      return fail("Laundry must be an amount of 0 or more.");
    if (!parse_money(minibar, &mb, 1) || mb < 0)      return fail("Minibar must be an amount of 0 or more.");

    tmp = *r;
    tmp.nights_stayed = (int)ns;
    tmp.room_service = rs; tmp.laundry = ld; tmp.minibar = mb;

    if (finalize) {
        Bill b;
        room = find_room(tmp.room_number);
        calc_bill(&tmp, &b);
        tmp.final_bill = b.total;
        tmp.state = RES_COMPLETED;
        if (room) room->status = ST_AVAILABLE;
        history_add("CHECK_OUT", tmp.guest_id, tmp.room_number,
                    "Reservation %d checked out, final bill %.2f", tmp.id, b.total);
    }
    *r = tmp;
    format_bill(r, out, out_size);
    return NULL;
}

/* ------------------------------------------------------------------ */
/* 7. Discount                                                         */
/* ------------------------------------------------------------------ */
const char *op_discount(const char *res_id, const char *percent, double *before_out, double *after_out)
{
    Reservation *r, tmp;
    Bill b0, b1;
    double pct;
    const char *e = get_res(res_id, &r);
    if (e) return e;
    if (!parse_money(percent, &pct, 0))
        return fail("Discount must be a number between %.0f and %.0f.", MIN_DISCOUNT, MAX_DISCOUNT);
    if (pct < MIN_DISCOUNT || pct > MAX_DISCOUNT)
        return fail("Discount of %.2f%% is not allowed. Enter a value from %.0f to %.0f. The bill is unchanged.",
                    pct, MIN_DISCOUNT, MAX_DISCOUNT);
    if (r->state == RES_CANCELLED) return fail("Reservation %d was cancelled.", r->id);
    if (r->state == RES_COMPLETED) return fail("Reservation %d is already checked out; its bill is final.", r->id);

    tmp = *r; tmp.discount_pct = 0;   calc_bill(&tmp, &b0);
    tmp.discount_pct = pct;           calc_bill(&tmp, &b1);
    r->discount_pct = pct;
    if (before_out) *before_out = b0.total;
    if (after_out)  *after_out  = b1.total;
    history_add("DISCOUNT", r->guest_id, r->room_number, "%.0f%% discount on reservation %d: %.2f -> %.2f",
                pct, r->id, b0.total, b1.total);
    return NULL;
}

/* ------------------------------------------------------------------ */
/* 8. Cancel reservation / remove room                                 */
/* ------------------------------------------------------------------ */
const char *op_cancel(const char *res_id, int dry_run)
{
    Reservation *r;
    Room *room;
    const char *e = get_res(res_id, &r);
    if (e) return e;
    if (r->state == RES_CHECKED_IN) return fail("Reservation %d is already checked in. Use Check-Out instead.", r->id);
    if (r->state == RES_COMPLETED)  return fail("Reservation %d is already completed.", r->id);
    if (r->state == RES_CANCELLED)  return fail("Reservation %d is already cancelled.", r->id);
    if (dry_run) return NULL;
    room = find_room(r->room_number);
    if (room && room->status == ST_RESERVED) room->status = ST_AVAILABLE;
    r->state = RES_CANCELLED;
    history_add("CANCEL", r->guest_id, r->room_number, "Reservation %d cancelled", r->id);
    return NULL;
}

const char *op_remove_room(const char *room_s, int dry_run)
{
    long rno;
    Room *room;
    int idx;
    if (!parse_long(room_s, &rno)) return fail("Room number must be a whole number.");
    room = find_room((int)rno);
    if (!room) return fail("Room %ld does not exist.", rno);
    if (room->status != ST_AVAILABLE)
        return fail("Room %d cannot be removed because it is %s. Only Available rooms can be removed.",
                    room->number, room_status_name(room->status));
    if (dry_run) return NULL;
    idx = (int)(room - g_rooms);
    memmove(&g_rooms[idx], &g_rooms[idx + 1], sizeof(Room) * (size_t)(g_room_count - idx - 1));
    g_room_count--;
    history_add("REMOVE_ROOM", "-", (int)rno, "Room %ld removed", rno);
    return NULL;
}

/* extra: put an Available room under maintenance, or bring it back */
const char *op_set_maintenance(const char *room_s, int on)
{
    long rno;
    Room *room;
    if (!parse_long(room_s, &rno)) return fail("Room number must be a whole number.");
    room = find_room((int)rno);
    if (!room) return fail("Room %ld does not exist.", rno);
    if (on) {
        if (room->status != ST_AVAILABLE)
            return fail("Only an Available room can be put under maintenance (room %d is %s).",
                        room->number, room_status_name(room->status));
        room->status = ST_MAINTENANCE;
        history_add("MAINTENANCE", "-", room->number, "Room %d put under maintenance", room->number);
    } else {
        if (room->status != ST_MAINTENANCE)
            return fail("Room %d is not under maintenance.", room->number);
        room->status = ST_AVAILABLE;
        history_add("MAINTENANCE", "-", room->number, "Room %d back in service", room->number);
    }
    return NULL;
}

/* ------------------------------------------------------------------ */
/* 10. Report                                                          */
/* ------------------------------------------------------------------ */
void build_report(Report *rep)
{
    int i, j, tcount[ROOM_TYPE_COUNT] = { 0 };
    memset(rep, 0, sizeof *rep);
    rep->total = g_room_count;
    for (i = 0; i < g_room_count; i++) {
        switch (g_rooms[i].status) {
        case ST_AVAILABLE:   rep->available++;   break;
        case ST_RESERVED:    rep->reserved++;    break;
        case ST_OCCUPIED:    rep->occupied++;    break;
        case ST_MAINTENANCE: rep->maintenance++; break;
        }
    }
    rep->occupancy = rep->total ? 100.0 * rep->occupied / rep->total : 0.0;

    for (i = 0; i < g_res_count; i++) {
        if (g_res[i].state == RES_COMPLETED) { rep->revenue += g_res[i].final_bill; rep->completed_stays++; }
        if (g_res[i].state != RES_CANCELLED) tcount[g_res[i].room_type]++;
    }
    snprintf(rep->top_type, sizeof rep->top_type, "N/A");
    for (i = 0; i < ROOM_TYPE_COUNT; i++)
        if (tcount[i] > rep->top_type_count) {
            rep->top_type_count = tcount[i];
            snprintf(rep->top_type, sizeof rep->top_type, "%s", room_type_name((RoomType)i));
        }

    snprintf(rep->top_guest_id, sizeof rep->top_guest_id, "-");
    snprintf(rep->top_guest_name, sizeof rep->top_guest_name, "N/A");
    for (i = 0; i < g_guest_count; i++) {
        int c = 0;
        for (j = 0; j < g_res_count; j++)
            if (g_res[j].state != RES_CANCELLED && strcmp(g_res[j].guest_id, g_guests[i].id) == 0) c++;
        if (c > rep->top_guest_count) {
            rep->top_guest_count = c;
            snprintf(rep->top_guest_id, sizeof rep->top_guest_id, "%s", g_guests[i].id);
            snprintf(rep->top_guest_name, sizeof rep->top_guest_name, "%s", g_guests[i].name);
        }
    }
}

void format_report(const Report *r, char *buf, size_t n)
{
    char today[11];
    today_str(today);
    snprintf(buf, n,
        "================================================\n"
        "        HOTEL SUMMARY REPORT  (%s)\n"
        "================================================\n"
        "Total rooms              : %d\n"
        "  Available              : %d\n"
        "  Reserved               : %d\n"
        "  Occupied               : %d\n"
        "  Under Maintenance      : %d\n"
        "------------------------------------------------\n"
        "Occupancy rate           : %.1f %%\n"
        "Completed stays          : %d\n"
        "Total revenue collected  : %.2f\n"
        "------------------------------------------------\n"
        "Most booked room type    : %s (%d booking%s)\n"
        "Most frequent guest      : %s%s%s (%d booking%s)\n"
        "================================================\n",
        today, r->total, r->available, r->reserved, r->occupied, r->maintenance,
        r->occupancy, r->completed_stays, r->revenue,
        r->top_type, r->top_type_count, r->top_type_count == 1 ? "" : "s",
        r->top_guest_name, r->top_guest_count ? " [" : "", r->top_guest_count ? r->top_guest_id : "",
        r->top_guest_count, r->top_guest_count == 1 ? "" : "s");
}

/* ------------------------------------------------------------------ */
/* Persistence (pipe-separated text files)                             */
/* ------------------------------------------------------------------ */
void set_data_dir(const char *dir) { snprintf(data_dir, sizeof data_dir, "%s", dir); }
const char *get_data_dir(void)     { return data_dir; }

static FILE *open_data(const char *name, const char *mode)
{
    char path[600];
    snprintf(path, sizeof path, "%s/%s", data_dir, name);
    return fopen(path, mode);
}

int save_all(void)
{
    FILE *f;
    int i;
    MKDIR(data_dir);

    if (!(f = open_data("rooms.txt", "w"))) return -1;
    for (i = 0; i < g_room_count; i++)
        fprintf(f, "%d|%d|%.2f|%d|%d\n", g_rooms[i].number, g_rooms[i].type, g_rooms[i].price,
                g_rooms[i].floor, g_rooms[i].status);
    fclose(f);

    if (!(f = open_data("guests.txt", "w"))) return -1;
    for (i = 0; i < g_guest_count; i++)
        fprintf(f, "%s|%s|%s|%s|%s\n", g_guests[i].id, g_guests[i].name, g_guests[i].phone,
                g_guests[i].national_id, g_guests[i].email);
    fclose(f);

    if (!(f = open_data("reservations.txt", "w"))) return -1;
    for (i = 0; i < g_res_count; i++) {
        const Reservation *r = &g_res[i];
        fprintf(f, "%d|%s|%d|%d|%.2f|%s|%d|%d|%.2f|%.2f|%.2f|%.2f|%.2f|%.2f|%d\n",
                r->id, r->guest_id, r->room_number, r->room_type, r->price, r->checkin, r->nights,
                r->nights_stayed, r->expected, r->room_service, r->laundry, r->minibar,
                r->discount_pct, r->final_bill, r->state);
    }
    fclose(f);

    if (!(f = open_data("history.txt", "w"))) return -1;
    for (i = 0; i < g_hist_count; i++)
        fprintf(f, "%s|%s|%s|%d|%s\n", g_hist[i].stamp, g_hist[i].action, g_hist[i].guest_id,
                g_hist[i].room, g_hist[i].detail);
    fclose(f);
    return 0;
}

/* split a line in place on '|'; returns the number of fields */
static int split(char *line, char *fld[], int max)
{
    int n = 0;
    char *p = line;
    char *nl = strpbrk(line, "\r\n");
    if (nl) *nl = '\0';
    fld[n++] = p;
    while (*p && n < max) {
        if (*p == '|') { *p = '\0'; fld[n++] = p + 1; }
        p++;
    }
    return n;
}

int load_all(void)
{
    FILE *f;
    char line[1024], *fl[20];
    int skipped = 0, n;

    g_room_count = g_guest_count = g_res_count = g_hist_count = 0;
    next_res_id = FIRST_RES_ID;

    if ((f = open_data("rooms.txt", "r"))) {                    /* missing file = fine */
        while (fgets(line, sizeof line, f)) {
            Room *r;
            int t, s;
            n = split(line, fl, 20);
            t = n == 5 ? atoi(fl[1]) : -1;  s = n == 5 ? atoi(fl[4]) : -1;
            if (n != 5 || g_room_count >= MAX_ROOMS || t < 0 || t >= ROOM_TYPE_COUNT ||
                s < 0 || s > ST_MAINTENANCE) { skipped++; continue; }
            r = &g_rooms[g_room_count++];
            r->number = atoi(fl[0]); r->type = (RoomType)t; r->price = atof(fl[2]);
            r->floor = atoi(fl[3]);  r->status = (RoomStatus)s;
        }
        fclose(f);
    }
    if ((f = open_data("guests.txt", "r"))) {
        while (fgets(line, sizeof line, f)) {
            Guest *g;
            n = split(line, fl, 20);
            if (n != 5 || g_guest_count >= MAX_GUESTS) { skipped++; continue; }
            g = &g_guests[g_guest_count++];
            snprintf(g->id, sizeof g->id, "%s", fl[0]);
            snprintf(g->name, sizeof g->name, "%s", fl[1]);
            snprintf(g->phone, sizeof g->phone, "%s", fl[2]);
            snprintf(g->national_id, sizeof g->national_id, "%s", fl[3]);
            snprintf(g->email, sizeof g->email, "%s", fl[4]);
        }
        fclose(f);
    }
    if ((f = open_data("reservations.txt", "r"))) {
        while (fgets(line, sizeof line, f)) {
            Reservation *r;
            int t, s;
            n = split(line, fl, 20);
            t = n == 15 ? atoi(fl[3]) : -1;  s = n == 15 ? atoi(fl[14]) : -1;
            if (n != 15 || g_res_count >= MAX_RES || t < 0 || t >= ROOM_TYPE_COUNT ||
                s < 0 || s > RES_CANCELLED) { skipped++; continue; }
            r = &g_res[g_res_count++];
            memset(r, 0, sizeof *r);
            r->id = atoi(fl[0]);
            snprintf(r->guest_id, sizeof r->guest_id, "%s", fl[1]);
            r->room_number = atoi(fl[2]);  r->room_type = (RoomType)t;  r->price = atof(fl[4]);
            snprintf(r->checkin, sizeof r->checkin, "%s", fl[5]);
            r->nights = atoi(fl[6]);       r->nights_stayed = atoi(fl[7]);
            r->expected = atof(fl[8]);     r->room_service = atof(fl[9]);
            r->laundry = atof(fl[10]);     r->minibar = atof(fl[11]);
            r->discount_pct = atof(fl[12]); r->final_bill = atof(fl[13]);
            r->state = (ResState)s;
            if (r->id >= next_res_id) next_res_id = r->id + 1;
        }
        fclose(f);
    }
    if ((f = open_data("history.txt", "r"))) {
        while (fgets(line, sizeof line, f)) {
            HistoryEntry *h;
            n = split(line, fl, 5);
            if (n != 5 || g_hist_count >= MAX_HISTORY) { skipped++; continue; }
            h = &g_hist[g_hist_count++];
            snprintf(h->stamp, sizeof h->stamp, "%s", fl[0]);
            snprintf(h->action, sizeof h->action, "%s", fl[1]);
            snprintf(h->guest_id, sizeof h->guest_id, "%s", fl[2]);
            h->room = atoi(fl[3]);
            snprintf(h->detail, sizeof h->detail, "%s", fl[4]);
        }
        fclose(f);
    }
    return skipped;
}
