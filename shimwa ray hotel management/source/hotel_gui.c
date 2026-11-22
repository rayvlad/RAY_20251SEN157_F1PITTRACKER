/*
 * hotel_gui.c - GTK 3 user interface for the Hotel Reservation and
 * Management System. All rules live in hotel_logic.c; this file only
 * collects input, calls the logic, and shows the results.
 */
#include <gtk/gtk.h>
#include <locale.h>
#include <string.h>
#include <stdio.h>
#include <stdlib.h>
#include "hotel.h"

/* ---------------- widgets and models ---------------- */
static GtkWidget *main_win, *notebook, *rooms_view, *guests_view, *res_view, *hist_view;
static GtkWidget *search_entry, *status_label;
static GtkListStore *rooms_store, *guests_store, *res_store, *hist_store;
static GtkTreeModelFilter *hist_filter;
static GtkWidget *dialog_parent;       /* the window message boxes should sit on */

enum { RC_NUM, RC_TYPE, RC_FLOOR, RC_PRICE, RC_STATUS, RC_BG, RC_FG, RC_N };
enum { GC_ID, GC_NAME, GC_PHONE, GC_NATID, GC_EMAIL, GC_N };
enum { SC_ID, SC_GUEST, SC_ROOM, SC_DATE, SC_NIGHTS, SC_EXPECTED, SC_STATE, SC_FINAL, SC_N };
enum { HC_TIME, HC_ACTION, HC_GUEST, HC_ROOM, HC_DETAIL, HC_N };

/* ---------------- message boxes ---------------- */
static void msg(GtkMessageType type, const char *title, const char *fmt, va_list ap)
{
    char *text = g_strdup_vprintf(fmt, ap);
    GtkWidget *d = gtk_message_dialog_new(GTK_WINDOW(dialog_parent ? dialog_parent : main_win),
                                          GTK_DIALOG_MODAL, type, GTK_BUTTONS_OK, "%s", text);
    gtk_window_set_title(GTK_WINDOW(d), title);
    gtk_dialog_run(GTK_DIALOG(d));
    gtk_widget_destroy(d);
    g_free(text);
}
static void show_info(const char *title, const char *fmt, ...)
{ va_list ap; va_start(ap, fmt); msg(GTK_MESSAGE_INFO, title, fmt, ap); va_end(ap); }
static void show_error(const char *fmt, ...)
{ va_list ap; va_start(ap, fmt); msg(GTK_MESSAGE_ERROR, "Error", fmt, ap); va_end(ap); }

static gboolean confirm(const char *fmt, ...)
{
    va_list ap;
    char *text;
    GtkWidget *d;
    int resp;
    va_start(ap, fmt); text = g_strdup_vprintf(fmt, ap); va_end(ap);
    d = gtk_message_dialog_new(GTK_WINDOW(dialog_parent ? dialog_parent : main_win), GTK_DIALOG_MODAL,
                               GTK_MESSAGE_QUESTION, GTK_BUTTONS_YES_NO, "%s", text);
    gtk_window_set_title(GTK_WINDOW(d), "Please confirm");
    resp = gtk_dialog_run(GTK_DIALOG(d));
    gtk_widget_destroy(d);
    g_free(text);
    return resp == GTK_RESPONSE_YES;
}

/* ---------------- generic input form ---------------- */
typedef struct {
    const char *label;
    const char *combo;       /* "A|B|C" -> drop-down list, NULL -> text entry */
    const char *def;         /* default text */
    char        value[128];
    GtkWidget  *w;
} Field;
#define FIELD(l, c, d) { l, c, d, "", NULL }

/* A validator runs the real operation; it returns NULL when done or an error text. */
typedef const char *(*Validator)(Field *f, int n);

static gboolean form_dialog(const char *title, const char *ok_label, Field *f, int n, Validator check)
{
    GtkWidget *d, *grid, *area;
    GtkWidget *saved_parent = dialog_parent;
    int i, resp;
    gboolean ok = FALSE;

    d = gtk_dialog_new_with_buttons(title, GTK_WINDOW(main_win), GTK_DIALOG_MODAL,
                                    "_Cancel", GTK_RESPONSE_CANCEL, ok_label, GTK_RESPONSE_OK, NULL);
    gtk_dialog_set_default_response(GTK_DIALOG(d), GTK_RESPONSE_OK);
    area = gtk_dialog_get_content_area(GTK_DIALOG(d));
    grid = gtk_grid_new();
    gtk_grid_set_row_spacing(GTK_GRID(grid), 8);
    gtk_grid_set_column_spacing(GTK_GRID(grid), 12);
    gtk_container_set_border_width(GTK_CONTAINER(grid), 14);
    gtk_container_add(GTK_CONTAINER(area), grid);

    for (i = 0; i < n; i++) {
        GtkWidget *lbl = gtk_label_new(f[i].label);
        gtk_widget_set_halign(lbl, GTK_ALIGN_START);
        gtk_grid_attach(GTK_GRID(grid), lbl, 0, i, 1, 1);
        if (f[i].combo) {
            gchar **opt = g_strsplit(f[i].combo, "|", 0);
            int k;
            f[i].w = gtk_combo_box_text_new();
            for (k = 0; opt[k]; k++)
                gtk_combo_box_text_append_text(GTK_COMBO_BOX_TEXT(f[i].w), opt[k]);
            gtk_combo_box_set_active(GTK_COMBO_BOX(f[i].w), 0);
            g_strfreev(opt);
        } else {
            f[i].w = gtk_entry_new();
            gtk_entry_set_width_chars(GTK_ENTRY(f[i].w), 28);
            gtk_entry_set_activates_default(GTK_ENTRY(f[i].w), TRUE);
            if (f[i].def) gtk_entry_set_text(GTK_ENTRY(f[i].w), f[i].def);
        }
        gtk_widget_set_hexpand(f[i].w, TRUE);
        gtk_grid_attach(GTK_GRID(grid), f[i].w, 1, i, 1, 1);
    }
    gtk_widget_show_all(d);
    dialog_parent = d;

    for (;;) {
        resp = gtk_dialog_run(GTK_DIALOG(d));
        if (resp != GTK_RESPONSE_OK) break;
        for (i = 0; i < n; i++) {
            if (f[i].combo) {
                gchar *t = gtk_combo_box_text_get_active_text(GTK_COMBO_BOX_TEXT(f[i].w));
                g_strlcpy(f[i].value, t ? t : "", sizeof f[i].value);
                g_free(t);
            } else {
                g_strlcpy(f[i].value, gtk_entry_get_text(GTK_ENTRY(f[i].w)), sizeof f[i].value);
            }
        }
        if (check) {
            const char *err = check(f, n);
            if (err) { show_error("%s", err); continue; }   /* keep the form open */
        }
        ok = TRUE;
        break;
    }
    dialog_parent = saved_parent;
    gtk_widget_destroy(d);
    return ok;
}

/* ---------------- text popup with "save to file" ---------------- */
static void text_popup(const char *title, const char *text, const char *default_name)
{
    GtkWidget *d, *sw, *tv;
    GtkWidget *saved_parent = dialog_parent;
    int resp;

    d = gtk_dialog_new_with_buttons(title, GTK_WINDOW(main_win), GTK_DIALOG_MODAL,
                                    "_Save to text file", GTK_RESPONSE_ACCEPT,
                                    "_Close", GTK_RESPONSE_CLOSE, NULL);
    gtk_window_set_default_size(GTK_WINDOW(d), 560, 520);
    tv = gtk_text_view_new();
    gtk_text_view_set_editable(GTK_TEXT_VIEW(tv), FALSE);
    gtk_text_view_set_monospace(GTK_TEXT_VIEW(tv), TRUE);
    gtk_text_view_set_left_margin(GTK_TEXT_VIEW(tv), 10);
    gtk_text_view_set_top_margin(GTK_TEXT_VIEW(tv), 8);
    gtk_text_buffer_set_text(gtk_text_view_get_buffer(GTK_TEXT_VIEW(tv)), text, -1);
    sw = gtk_scrolled_window_new(NULL, NULL);
    gtk_container_add(GTK_CONTAINER(sw), tv);
    gtk_box_pack_start(GTK_BOX(gtk_dialog_get_content_area(GTK_DIALOG(d))), sw, TRUE, TRUE, 0);
    gtk_widget_show_all(d);
    dialog_parent = d;

    while ((resp = gtk_dialog_run(GTK_DIALOG(d))) == GTK_RESPONSE_ACCEPT) {
        GtkWidget *fc = gtk_file_chooser_dialog_new("Save as text file", GTK_WINDOW(d),
                            GTK_FILE_CHOOSER_ACTION_SAVE, "_Cancel", GTK_RESPONSE_CANCEL,
                            "_Save", GTK_RESPONSE_ACCEPT, NULL);
        gtk_file_chooser_set_do_overwrite_confirmation(GTK_FILE_CHOOSER(fc), TRUE);
        gtk_file_chooser_set_current_name(GTK_FILE_CHOOSER(fc), default_name);
        if (gtk_dialog_run(GTK_DIALOG(fc)) == GTK_RESPONSE_ACCEPT) {
            char *path = gtk_file_chooser_get_filename(GTK_FILE_CHOOSER(fc));
            GError *err = NULL;
            if (g_file_set_contents(path, text, -1, &err))
                show_info("Saved", "File saved:\n%s", path);
            else { show_error("Could not save the file: %s", err->message); g_error_free(err); }
            g_free(path);
        }
        gtk_widget_destroy(fc);
    }
    dialog_parent = saved_parent;
    gtk_widget_destroy(d);
}

/* ---------------- table helpers ---------------- */
static void add_col(GtkWidget *view, const char *title, int col, int bg, int fg)
{
    GtkCellRenderer *r = gtk_cell_renderer_text_new();
    GtkTreeViewColumn *c = (bg >= 0)
        ? gtk_tree_view_column_new_with_attributes(title, r, "text", col, "background", bg,
                                                   "foreground", fg, NULL)
        : gtk_tree_view_column_new_with_attributes(title, r, "text", col, NULL);
    gtk_tree_view_column_set_resizable(c, TRUE);
    gtk_tree_view_column_set_sort_column_id(c, col);
    gtk_tree_view_append_column(GTK_TREE_VIEW(view), c);
}

static GtkWidget *scrolled(GtkWidget *child)
{
    GtkWidget *sw = gtk_scrolled_window_new(NULL, NULL);
    gtk_container_add(GTK_CONTAINER(sw), child);
    return sw;
}

/* value of an integer column in the selected row, or -1 */
static int selected_int(GtkWidget *view, int col)
{
    GtkTreeModel *m;
    GtkTreeIter it;
    gint v = -1;
    if (gtk_tree_selection_get_selected(gtk_tree_view_get_selection(GTK_TREE_VIEW(view)), &m, &it))
        gtk_tree_model_get(m, &it, col, &v, -1);
    return v;
}
static const char *sel_default(GtkWidget *view, int col, char *buf, size_t n)
{
    int v = selected_int(view, col);
    if (v < 0) return "";
    snprintf(buf, n, "%d", v);
    return buf;
}

/* ---------------- refresh ---------------- */
static void refresh_all(void)
{
    int i;
    GtkTreeIter it;
    char buf[64], buf2[64];

    gtk_list_store_clear(rooms_store);
    for (i = 0; i < g_room_count; i++) {
        const Room *r = &g_rooms[i];
        const char *bg, *fg = "#ffffff";
        switch (r->status) {
        case ST_AVAILABLE: bg = "#2e9e44"; break;                 /* green  */
        case ST_RESERVED:  bg = "#f39c12"; fg = "#000000"; break; /* orange */
        case ST_OCCUPIED:  bg = "#d93025"; break;                 /* red    */
        default:           bg = "#7f8c8d"; break;                 /* grey   */
        }
        snprintf(buf, sizeof buf, "%.2f", r->price);
        gtk_list_store_append(rooms_store, &it);
        gtk_list_store_set(rooms_store, &it, RC_NUM, r->number, RC_TYPE, room_type_name(r->type),
                           RC_FLOOR, r->floor, RC_PRICE, buf, RC_STATUS, room_status_name(r->status),
                           RC_BG, bg, RC_FG, fg, -1);
    }

    gtk_list_store_clear(guests_store);
    for (i = 0; i < g_guest_count; i++) {
        const Guest *g = &g_guests[i];
        gtk_list_store_append(guests_store, &it);
        gtk_list_store_set(guests_store, &it, GC_ID, g->id, GC_NAME, g->name, GC_PHONE, g->phone,
                           GC_NATID, g->national_id, GC_EMAIL, g->email, -1);
    }

    gtk_list_store_clear(res_store);
    for (i = 0; i < g_res_count; i++) {
        const Reservation *r = &g_res[i];
        snprintf(buf, sizeof buf, "%.2f", r->expected);
        snprintf(buf2, sizeof buf2, r->state == RES_COMPLETED ? "%.2f" : "-", r->final_bill);
        gtk_list_store_append(res_store, &it);
        gtk_list_store_set(res_store, &it, SC_ID, r->id, SC_GUEST, r->guest_id, SC_ROOM, r->room_number,
                           SC_DATE, r->checkin, SC_NIGHTS, r->nights, SC_EXPECTED, buf,
                           SC_STATE, res_state_name(r->state), SC_FINAL, buf2, -1);
    }

    gtk_list_store_clear(hist_store);
    for (i = 0; i < g_hist_count; i++) {
        const HistoryEntry *h = &g_hist[i];
        snprintf(buf, sizeof buf, h->room ? "%d" : "-", h->room);
        gtk_list_store_append(hist_store, &it);
        gtk_list_store_set(hist_store, &it, HC_TIME, h->stamp, HC_ACTION, h->action,
                           HC_GUEST, h->guest_id, HC_ROOM, buf, HC_DETAIL, h->detail, -1);
    }

    { Report rep; char s[300];
      build_report(&rep);
      snprintf(s, sizeof s, "Rooms: %d  |  Available: %d  Reserved: %d  Occupied: %d  Maintenance: %d  |  "
               "Guests: %d  |  Reservations: %d  |  Data folder: %s",
               rep.total, rep.available, rep.reserved, rep.occupied, rep.maintenance,
               g_guest_count, g_res_count, get_data_dir());
      gtk_label_set_text(GTK_LABEL(status_label), s); }
}

/* save after every successful operation, then redraw */
static void commit(void)
{
    if (save_all() != 0)
        show_error("Warning: the data files could not be written to\n%s", get_data_dir());
    refresh_all();
}

/* ---------------- validators (they perform the operation) ---------------- */
static const char *v_add_room(Field *f, int n)  { (void)n; return op_add_room(f[0].value, f[1].value, f[2].value, f[3].value); }
static const char *v_guest(Field *f, int n)     { (void)n; return op_register_guest(f[0].value, f[1].value, f[2].value, f[3].value, f[4].value); }
static int    last_res_id;
static double last_amount;
static const char *v_reserve(Field *f, int n)   { (void)n; return op_reserve(f[0].value, f[1].value, f[2].value, f[3].value, &last_res_id, &last_amount); }
static const char *v_checkin(Field *f, int n)   { (void)n; return op_check_in(f[0].value); }
static char bill_text[4096];
static const char *v_bill(Field *f, int n)      { (void)n; return op_bill(f[0].value, f[1].value, f[2].value, f[3].value, f[4].value, 0, bill_text, sizeof bill_text); }
static const char *v_checkout(Field *f, int n)  { (void)n; return op_bill(f[0].value, f[1].value, f[2].value, f[3].value, f[4].value, 1, bill_text, sizeof bill_text); }
static double disc_before, disc_after;
static const char *v_discount(Field *f, int n)  { (void)n; return op_discount(f[0].value, f[1].value, &disc_before, &disc_after); }
static const char *v_cancel_dry(Field *f, int n){ (void)n; return op_cancel(f[0].value, 1); }
static const char *v_remove_dry(Field *f, int n){ (void)n; return op_remove_room(f[0].value, 1); }
static const char *v_maint(Field *f, int n)     { (void)n; return op_set_maintenance(f[0].value, strcmp(f[1].value, "Under Maintenance") == 0); }

/* ---------------- button handlers ---------------- */
static void on_add_room(GtkWidget *w, gpointer d)
{
    Field f[4] = { FIELD("Room number", NULL, ""), FIELD("Room type", "Single|Double|Suite", NULL),
                   FIELD("Price per night", NULL, ""), FIELD("Floor number", NULL, "") };
    (void)w; (void)d;
    if (!form_dialog("Add Room", "_Save", f, 4, v_add_room)) return;
    commit();
    show_info("Room saved", "Room %s (%s, floor %s, %s per night) was saved.",
              f[0].value, f[1].value, f[3].value, f[2].value);
}

static void on_register_guest(GtkWidget *w, gpointer d)
{
    Field f[5] = { FIELD("Guest ID", NULL, ""), FIELD("Full name", NULL, ""), FIELD("Phone number (digits only)", NULL, ""),
                   FIELD("National ID / passport", NULL, ""), FIELD("Email", NULL, "") };
    (void)w; (void)d;
    if (!form_dialog("Register Guest", "_Register", f, 5, v_guest)) return;
    commit();
    show_info("Guest registered", "%s (ID %s) was added to the guest list.", f[1].value, f[0].value);
}

static void on_reserve(GtkWidget *w, gpointer d)
{
    char today[11], rsel[16], gsel[1] = "";
    Field f[4] = { FIELD("Guest ID", NULL, gsel), FIELD("Room number", NULL, NULL),
                   FIELD("Check-in date (YYYY-MM-DD)", NULL, NULL), FIELD("Number of nights (1-30)", NULL, "1") };
    (void)w; (void)d;
    today_str(today);
    f[1].def = sel_default(rooms_view, RC_NUM, rsel, sizeof rsel);
    f[2].def = today;
    if (!form_dialog("Make Reservation", "_Reserve", f, 4, v_reserve)) return;
    commit();
    show_info("Reservation confirmed", "Reservation ID: %d\nRoom: %s\nExpected amount: %.2f",
              last_res_id, f[1].value, last_amount);
}

static void on_check_in(GtkWidget *w, gpointer d)
{
    char sel[16];
    Field f[1] = { FIELD("Reservation ID", NULL, NULL) };
    (void)w; (void)d;
    f[0].def = sel_default(res_view, SC_ID, sel, sizeof sel);
    if (!form_dialog("Check-In", "_Check in", f, 1, v_checkin)) return;
    commit();
    show_info("Checked in", "Reservation %s is checked in. The room is now Occupied.", f[0].value);
}

static void bill_fields(Field *f, char *sel)
{
    f[0] = (Field)FIELD("Reservation ID", NULL, NULL);
    f[1] = (Field)FIELD("Nights stayed (blank = as booked)", NULL, "");
    f[2] = (Field)FIELD("Room service amount", NULL, "0");
    f[3] = (Field)FIELD("Laundry amount", NULL, "0");
    f[4] = (Field)FIELD("Minibar amount", NULL, "0");
    f[0].def = sel_default(res_view, SC_ID, sel, 16);
}

static void on_check_out(GtkWidget *w, gpointer d)
{
    char sel[16], title[64];
    Field f[5];
    (void)w; (void)d;
    bill_fields(f, sel);
    if (!form_dialog("Check-Out", "_Check out", f, 5, v_checkout)) return;
    commit();
    snprintf(title, sizeof title, "bill_%s.txt", f[0].value);
    show_info("Checked out", "Reservation %s is checked out. The room is Available again.", f[0].value);
    text_popup("Final bill", bill_text, title);
}

static void on_bill(GtkWidget *w, gpointer d)
{
    char sel[16], title[64];
    Field f[5];
    (void)w; (void)d;
    bill_fields(f, sel);
    if (!form_dialog("Generate Bill", "_Generate", f, 5, v_bill)) return;
    commit();
    snprintf(title, sizeof title, "bill_%s.txt", f[0].value);
    text_popup("Bill", bill_text, title);
}

static void on_discount(GtkWidget *w, gpointer d)
{
    char sel[16];
    Field f[2] = { FIELD("Reservation ID", NULL, NULL), FIELD("Discount percentage (5 to 25)", NULL, "10") };
    (void)w; (void)d;
    f[0].def = sel_default(res_view, SC_ID, sel, sizeof sel);
    if (!form_dialog("Apply Discount", "_Apply", f, 2, v_discount)) return;
    commit();
    show_info("Discount applied", "Reservation %s: %s%% discount.\nBill before discount: %.2f\nBill after discount: %.2f",
              f[0].value, f[1].value, disc_before, disc_after);
}

static void on_cancel(GtkWidget *w, gpointer d)
{
    char sel[16];
    Field f[1] = { FIELD("Reservation ID", NULL, NULL) };
    (void)w; (void)d;
    f[0].def = sel_default(res_view, SC_ID, sel, sizeof sel);
    if (!form_dialog("Cancel Reservation", "_Continue", f, 1, v_cancel_dry)) return;
    if (!confirm("Cancel reservation %s? The room will return to Available.", f[0].value)) return;
    op_cancel(f[0].value, 0);
    commit();
    show_info("Cancelled", "Reservation %s was cancelled.", f[0].value);
}

static void on_remove_room(GtkWidget *w, gpointer d)
{
    char sel[16];
    Field f[1] = { FIELD("Room number", NULL, NULL) };
    (void)w; (void)d;
    f[0].def = sel_default(rooms_view, RC_NUM, sel, sizeof sel);
    if (!form_dialog("Remove Room", "_Continue", f, 1, v_remove_dry)) return;
    if (!confirm("Permanently remove room %s?", f[0].value)) return;
    op_remove_room(f[0].value, 0);
    commit();
    show_info("Room removed", "Room %s was removed.", f[0].value);
}

static void on_maintenance(GtkWidget *w, gpointer d)
{
    char sel[16];
    Field f[2] = { FIELD("Room number", NULL, NULL), FIELD("Set status to", "Under Maintenance|Available", NULL) };
    (void)w; (void)d;
    f[0].def = sel_default(rooms_view, RC_NUM, sel, sizeof sel);
    if (!form_dialog("Room Maintenance", "_Apply", f, 2, v_maint)) return;
    commit();
    show_info("Status changed", "Room %s is now %s.", f[0].value, f[1].value);
}

static void on_report(GtkWidget *w, gpointer d)
{
    Report rep;
    char text[2048];
    (void)w; (void)d;
    build_report(&rep);
    format_report(&rep, text, sizeof text);
    text_popup("Summary report", text, "hotel_report.txt");
}

/* history search: matches guest ID or room number (partial, case-insensitive) */
static gboolean hist_visible(GtkTreeModel *m, GtkTreeIter *it, gpointer d)
{
    const char *q = gtk_entry_get_text(GTK_ENTRY(search_entry));
    gchar *guest = NULL, *room = NULL, *gl, *ql;
    gboolean vis;
    (void)d;
    if (!q || !*q) return TRUE;
    gtk_tree_model_get(m, it, HC_GUEST, &guest, HC_ROOM, &room, -1);
    gl = g_ascii_strdown(guest ? guest : "", -1);
    ql = g_ascii_strdown(q, -1);
    g_strstrip(ql);
    vis = strstr(gl, ql) != NULL || (room && strstr(room, ql) != NULL);
    g_free(gl); g_free(ql); g_free(guest); g_free(room);
    return vis;
}
static void on_search_changed(GtkEditable *e, gpointer d)
{ (void)e; (void)d; gtk_tree_model_filter_refilter(hist_filter); }

static void on_destroy(GtkWidget *w, gpointer d)
{
    (void)w; (void)d;
    save_all();                  /* persist everything when the program closes */
    gtk_main_quit();
}

/* ---------------- window construction ---------------- */
static void build_ui(void)
{
    GtkWidget *vbox, *flow, *page, *bar;
    GtkCssProvider *css;
    int i;
    static const struct { const char *label; GCallback cb; } buttons[] = {
        { "Add Room", G_CALLBACK(on_add_room) },       { "Register Guest", G_CALLBACK(on_register_guest) },
        { "Make Reservation", G_CALLBACK(on_reserve) },{ "Check-In", G_CALLBACK(on_check_in) },
        { "Check-Out", G_CALLBACK(on_check_out) },     { "Generate Bill", G_CALLBACK(on_bill) },
        { "Apply Discount", G_CALLBACK(on_discount) }, { "Cancel Reservation", G_CALLBACK(on_cancel) },
        { "Remove Room", G_CALLBACK(on_remove_room) }, { "Room Maintenance", G_CALLBACK(on_maintenance) },
        { "Generate Report", G_CALLBACK(on_report) },
    };

    main_win = gtk_window_new(GTK_WINDOW_TOPLEVEL);
    gtk_window_set_title(GTK_WINDOW(main_win), "Hotel Reservation and Management System");
    gtk_window_set_default_size(GTK_WINDOW(main_win), 1020, 640);
    g_signal_connect(main_win, "destroy", G_CALLBACK(on_destroy), NULL);

    css = gtk_css_provider_new();
    gtk_css_provider_load_from_data(css,
        "button { padding: 6px 12px; } .status { padding: 6px 10px; font-size: 90%; }", -1, NULL);
    gtk_style_context_add_provider_for_screen(gdk_screen_get_default(), GTK_STYLE_PROVIDER(css),
                                              GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);

    vbox = gtk_box_new(GTK_ORIENTATION_VERTICAL, 6);
    gtk_container_add(GTK_CONTAINER(main_win), vbox);

    flow = gtk_flow_box_new();
    gtk_flow_box_set_selection_mode(GTK_FLOW_BOX(flow), GTK_SELECTION_NONE);
    gtk_flow_box_set_max_children_per_line(GTK_FLOW_BOX(flow), 11);
    gtk_flow_box_set_column_spacing(GTK_FLOW_BOX(flow), 4);
    gtk_flow_box_set_row_spacing(GTK_FLOW_BOX(flow), 4);
    gtk_container_set_border_width(GTK_CONTAINER(flow), 6);
    for (i = 0; i < (int)(sizeof buttons / sizeof buttons[0]); i++) {
        GtkWidget *b = gtk_button_new_with_label(buttons[i].label);
        g_signal_connect(b, "clicked", buttons[i].cb, NULL);
        gtk_flow_box_insert(GTK_FLOW_BOX(flow), b, -1);
    }
    gtk_box_pack_start(GTK_BOX(vbox), flow, FALSE, FALSE, 0);

    notebook = gtk_notebook_new();
    gtk_box_pack_start(GTK_BOX(vbox), notebook, TRUE, TRUE, 0);

    /* Rooms */
    rooms_store = gtk_list_store_new(RC_N, G_TYPE_INT, G_TYPE_STRING, G_TYPE_INT, G_TYPE_STRING,
                                     G_TYPE_STRING, G_TYPE_STRING, G_TYPE_STRING);
    rooms_view = gtk_tree_view_new_with_model(GTK_TREE_MODEL(rooms_store));
    add_col(rooms_view, "Room No.", RC_NUM, RC_BG, RC_FG);
    add_col(rooms_view, "Type", RC_TYPE, RC_BG, RC_FG);
    add_col(rooms_view, "Floor", RC_FLOOR, RC_BG, RC_FG);
    add_col(rooms_view, "Price / night", RC_PRICE, RC_BG, RC_FG);
    add_col(rooms_view, "Status", RC_STATUS, RC_BG, RC_FG);
    gtk_notebook_append_page(GTK_NOTEBOOK(notebook), scrolled(rooms_view), gtk_label_new("Rooms"));

    /* Guests */
    guests_store = gtk_list_store_new(GC_N, G_TYPE_STRING, G_TYPE_STRING, G_TYPE_STRING, G_TYPE_STRING, G_TYPE_STRING);
    guests_view = gtk_tree_view_new_with_model(GTK_TREE_MODEL(guests_store));
    add_col(guests_view, "Guest ID", GC_ID, -1, -1);
    add_col(guests_view, "Full name", GC_NAME, -1, -1);
    add_col(guests_view, "Phone", GC_PHONE, -1, -1);
    add_col(guests_view, "National ID / Passport", GC_NATID, -1, -1);
    add_col(guests_view, "Email", GC_EMAIL, -1, -1);
    gtk_notebook_append_page(GTK_NOTEBOOK(notebook), scrolled(guests_view), gtk_label_new("Guests"));

    /* Reservations */
    res_store = gtk_list_store_new(SC_N, G_TYPE_INT, G_TYPE_STRING, G_TYPE_INT, G_TYPE_STRING, G_TYPE_INT,
                                   G_TYPE_STRING, G_TYPE_STRING, G_TYPE_STRING);
    res_view = gtk_tree_view_new_with_model(GTK_TREE_MODEL(res_store));
    add_col(res_view, "Reservation ID", SC_ID, -1, -1);
    add_col(res_view, "Guest ID", SC_GUEST, -1, -1);
    add_col(res_view, "Room", SC_ROOM, -1, -1);
    add_col(res_view, "Check-in", SC_DATE, -1, -1);
    add_col(res_view, "Nights", SC_NIGHTS, -1, -1);
    add_col(res_view, "Expected amount", SC_EXPECTED, -1, -1);
    add_col(res_view, "State", SC_STATE, -1, -1);
    add_col(res_view, "Final bill", SC_FINAL, -1, -1);
    gtk_notebook_append_page(GTK_NOTEBOOK(notebook), scrolled(res_view), gtk_label_new("Reservations"));

    /* History with search box */
    hist_store = gtk_list_store_new(HC_N, G_TYPE_STRING, G_TYPE_STRING, G_TYPE_STRING, G_TYPE_STRING, G_TYPE_STRING);
    hist_filter = GTK_TREE_MODEL_FILTER(gtk_tree_model_filter_new(GTK_TREE_MODEL(hist_store), NULL));
    gtk_tree_model_filter_set_visible_func(hist_filter, hist_visible, NULL, NULL);
    hist_view = gtk_tree_view_new_with_model(GTK_TREE_MODEL(hist_filter));
    add_col(hist_view, "Date / time", HC_TIME, -1, -1);
    add_col(hist_view, "Operation", HC_ACTION, -1, -1);
    add_col(hist_view, "Guest ID", HC_GUEST, -1, -1);
    add_col(hist_view, "Room", HC_ROOM, -1, -1);
    add_col(hist_view, "Details", HC_DETAIL, -1, -1);
    page = gtk_box_new(GTK_ORIENTATION_VERTICAL, 4);
    bar = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 6);
    gtk_container_set_border_width(GTK_CONTAINER(bar), 6);
    gtk_box_pack_start(GTK_BOX(bar), gtk_label_new("Search by guest ID or room number:"), FALSE, FALSE, 0);
    search_entry = gtk_search_entry_new();
    gtk_widget_set_hexpand(search_entry, TRUE);
    g_signal_connect(search_entry, "changed", G_CALLBACK(on_search_changed), NULL);
    gtk_box_pack_start(GTK_BOX(bar), search_entry, TRUE, TRUE, 0);
    gtk_box_pack_start(GTK_BOX(page), bar, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(page), scrolled(hist_view), TRUE, TRUE, 0);
    gtk_notebook_append_page(GTK_NOTEBOOK(notebook), page, gtk_label_new("Reservation History"));

    status_label = gtk_label_new("");
    gtk_widget_set_halign(status_label, GTK_ALIGN_START);
    gtk_label_set_ellipsize(GTK_LABEL(status_label), PANGO_ELLIPSIZE_MIDDLE);
    gtk_style_context_add_class(gtk_widget_get_style_context(status_label), "status");
    gtk_box_pack_start(GTK_BOX(vbox), status_label, FALSE, FALSE, 0);

    refresh_all();
}

#ifndef HOTEL_NO_MAIN
int main(int argc, char *argv[])
{
    const char *env;
    char *dir;
    gtk_init(&argc, &argv);
    setlocale(LC_NUMERIC, "C");          /* '.' as decimal point in files and bills */

    env = g_getenv("HOTEL_DATA_DIR");
    dir = env ? g_strdup(env) : g_build_filename(g_get_user_data_dir(), "HotelManager", NULL);
    g_mkdir_with_parents(dir, 0755);
    set_data_dir(dir);
    g_free(dir);
    load_all();                          /* a missing file is not an error */

    build_ui();
    gtk_widget_show_all(main_win);
    gtk_main();
    return 0;
}
#endif
