/*
 * hotel.h - Hotel Reservation and Management System
 * Data types and the public API of the logic module (hotel_logic.c).
 * The logic module knows nothing about the GUI: every operation takes the
 * raw text typed by the user, validates it, and returns NULL on success or a
 * human-readable error message on failure.
 */
#ifndef HOTEL_H
#define HOTEL_H

#include <stddef.h>

#define MAX_ROOMS     200
#define MAX_GUESTS    500
#define MAX_RES       2000
#define MAX_HISTORY   10000

#define ID_LEN        20
#define NAME_LEN      60
#define PHONE_LEN     20
#define NATID_LEN     30
#define EMAIL_LEN     60
#define DETAIL_LEN    160

#define VAT_RATE      0.18
#define FIRST_RES_ID  1001
#define MIN_NIGHTS    1
#define MAX_NIGHTS    30
#define MIN_DISCOUNT  5.0
#define MAX_DISCOUNT  25.0

/* ---- enumerations ---- */
typedef enum { ROOM_SINGLE, ROOM_DOUBLE, ROOM_SUITE, ROOM_TYPE_COUNT } RoomType;

typedef enum {
    ST_AVAILABLE, ST_RESERVED, ST_OCCUPIED, ST_MAINTENANCE
} RoomStatus;

typedef enum {
    RES_RESERVED, RES_CHECKED_IN, RES_COMPLETED, RES_CANCELLED
} ResState;

/* ---- records ---- */
typedef struct {
    int        number;
    RoomType   type;
    double     price;       /* per night */
    int        floor;
    RoomStatus status;
} Room;

typedef struct {
    char id[ID_LEN];
    char name[NAME_LEN];
    char phone[PHONE_LEN];
    char national_id[NATID_LEN];
    char email[EMAIL_LEN];
} Guest;

typedef struct {
    int      id;
    char     guest_id[ID_LEN];
    int      room_number;
    RoomType room_type;      /* copied at booking time (room may be removed later) */
    double   price;          /* price per night at booking time */
    char     checkin[12];    /* YYYY-MM-DD */
    int      nights;         /* nights booked */
    int      nights_stayed;  /* 0 until a bill is generated */
    double   expected;       /* price x nights */
    double   room_service, laundry, minibar;
    double   discount_pct;   /* 0 or 5..25 */
    double   final_bill;     /* set at check-out */
    ResState state;
} Reservation;

typedef struct {
    char stamp[20];          /* YYYY-MM-DD HH:MM:SS */
    char action[20];
    char guest_id[ID_LEN];   /* "-" if not applicable */
    int  room;               /* 0 if not applicable */
    char detail[DETAIL_LEN];
} HistoryEntry;

typedef struct {
    double room_charge, extras, subtotal;
    double discount_pct, discount_amt, taxable, vat, total;
} Bill;

typedef struct {
    int    total, available, reserved, occupied, maintenance;
    double occupancy, revenue;
    int    completed_stays;
    char   top_type[16];   int top_type_count;
    char   top_guest_id[ID_LEN], top_guest_name[NAME_LEN]; int top_guest_count;
} Report;

/* ---- the in-memory database (static arrays) ---- */
extern Room         g_rooms[MAX_ROOMS];        extern int g_room_count;
extern Guest        g_guests[MAX_GUESTS];      extern int g_guest_count;
extern Reservation  g_res[MAX_RES];            extern int g_res_count;
extern HistoryEntry g_hist[MAX_HISTORY];       extern int g_hist_count;

/* ---- names ---- */
const char *room_type_name(RoomType t);
const char *room_status_name(RoomStatus s);
const char *res_state_name(ResState s);

/* ---- lookup ---- */
Room        *find_room(int number);
Guest       *find_guest(const char *id);
Reservation *find_res(int id);
void         today_str(char out[11]);
int          is_valid_date(const char *s);

/* ---- operations: NULL = success, otherwise the error text ---- */
const char *op_add_room(const char *num, const char *type, const char *price, const char *floor);
const char *op_register_guest(const char *id, const char *name, const char *phone,
                              const char *national_id, const char *email);
const char *op_reserve(const char *guest_id, const char *room, const char *date,
                       const char *nights, int *res_id_out, double *amount_out);
const char *op_check_in(const char *res_id);
/* finalize = 0 -> provisional bill (Generate Bill); finalize = 1 -> check-out.
   Empty nights/extras mean "booked nights" / 0. The bill text is written to out. */
const char *op_bill(const char *res_id, const char *nights_stayed, const char *room_service,
                    const char *laundry, const char *minibar, int finalize,
                    char *out, size_t out_size);
const char *op_discount(const char *res_id, const char *percent,
                        double *before_out, double *after_out);
const char *op_cancel(const char *res_id, int dry_run);
const char *op_remove_room(const char *room, int dry_run);
const char *op_set_maintenance(const char *room, int on);

/* ---- billing / report ---- */
void calc_bill(const Reservation *r, Bill *b);
void format_bill(const Reservation *r, char *buf, size_t n);
void build_report(Report *rep);
void format_report(const Report *rep, char *buf, size_t n);

/* ---- history ---- */
void history_add(const char *action, const char *guest_id, int room, const char *fmt, ...);

/* ---- persistence ---- */
void set_data_dir(const char *dir);
const char *get_data_dir(void);
int  save_all(void);     /* 0 = ok */
int  load_all(void);     /* never fails if files are missing; returns lines skipped */

#endif
