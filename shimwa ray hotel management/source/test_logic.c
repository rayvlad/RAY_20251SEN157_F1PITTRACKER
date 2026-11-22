/* test_logic.c - automated tests for hotel_logic.c (no GUI needed).
   Build: gcc test_logic.c hotel_logic.c -o test_logic -lm && ./test_logic */
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include "hotel.h"

static int passed = 0, failed = 0, tc = 0;

/* expect: 1 = operation must succeed (NULL), 0 = must fail with text containing `needle` */
static void check(const char *name, const char *result, int expect_ok, const char *needle)
{
    int ok = expect_ok ? (result == NULL) : (result != NULL && (!needle || strstr(result, needle)));
    tc++;
    printf("TC%02d  %-58s %s\n", tc, name, ok ? "PASS" : "FAIL");
    if (!ok) printf("      got: %s\n", result ? result : "(success)");
    else if (!expect_ok) printf("      message: %s\n", result);
    ok ? passed++ : failed++;
}
static void check_true(const char *name, int cond)
{
    tc++;
    printf("TC%02d  %-58s %s\n", tc, name, cond ? "PASS" : "FAIL");
    cond ? passed++ : failed++;
}

int main(void)
{
    char bill[4096];
    int rid = 0;
    double amt = 0, before = 0, after = 0;
    Report rep;

    set_data_dir("test_data");
    system("rm -rf test_data");
    check_true("Start-up with no data files does not crash", load_all() == 0 && g_room_count == 0);

    /* ---- rooms ---- */
    check("Add valid room 101", op_add_room("101", "Single", "50", "1"), 1, NULL);
    check("Add room 102 (Double)", op_add_room("102", "Double", "80.50", "1"), 1, NULL);
    check("Add room 201 (Suite)", op_add_room("201", "Suite", "200", "2"), 1, NULL);
    check("Duplicate room number rejected", op_add_room("101", "Double", "70", "1"), 0, "unique");
    check("Price 0 rejected", op_add_room("103", "Single", "0", "1"), 0, "greater than 0");
    check("Negative price rejected", op_add_room("103", "Single", "-20", "1"), 0, "greater than 0");
    check("Letters in price rejected", op_add_room("103", "Single", "abc", "1"), 0, "greater than 0");
    check("Negative floor rejected", op_add_room("103", "Single", "50", "-1"), 0, "Floor");
    check("Floor 0 (ground floor) accepted", op_add_room("001", "Single", "40", "0"), 1, NULL);
    check("Unknown room type rejected", op_add_room("104", "Penthouse", "50", "1"), 0, "Single, Double or Suite");

    /* ---- guests ---- */
    check("Register valid guest G1", op_register_guest("G1", "Alice Uwase", "0781234567", "1199080012345678", "alice@mail.com"), 1, NULL);
    check("Register valid guest G2", op_register_guest("G2", "Bob Smith", "0722000111", "P1234567", ""), 1, NULL);
    check("Duplicate guest ID rejected", op_register_guest("G1", "Eve", "0780000000", "", ""), 0, "already registered");
    check("Empty name rejected", op_register_guest("G3", "   ", "0780000000", "", ""), 0, "name cannot be empty");
    check("Empty phone rejected", op_register_guest("G3", "Carl", "", "", ""), 0, "Phone number cannot be empty");
    check("Phone with letters rejected", op_register_guest("G3", "Carl", "07ab45", "", ""), 0, "digits only");
    check("Phone with '+' / spaces rejected", op_register_guest("G3", "Carl", "+250 788", "", ""), 0, "digits only");

    /* ---- reservations ---- */
    check("Reserve room 101 for 3 nights", op_reserve("G1", "101", "2026-12-01", "3", &rid, &amt), 1, NULL);
    check_true("Reservation ID is 1001 and amount = 50 x 3 = 150", rid == 1001 && amt == 150.0);
    check_true("Room 101 is now Reserved", find_room(101)->status == ST_RESERVED);
    check("Reserve already-reserved room rejected", op_reserve("G2", "101", "2026-12-01", "2", &rid, &amt), 0, "not available");
    check("Reserve non-existent room rejected", op_reserve("G2", "999", "2026-12-01", "2", &rid, &amt), 0, "does not exist");
    check("Reserve with unknown guest rejected", op_reserve("G9", "102", "2026-12-01", "2", &rid, &amt), 0, "not registered");
    check("0 nights rejected", op_reserve("G2", "102", "2026-12-01", "0", &rid, &amt), 0, "1 to 30");
    check("31 nights rejected", op_reserve("G2", "102", "2026-12-01", "31", &rid, &amt), 0, "1 to 30");
    check("Invalid date (31 Nov) rejected", op_reserve("G2", "102", "2026-11-31", "2", &rid, &amt), 0, "real date");
    check("Malformed date rejected", op_reserve("G2", "102", "01/12/2026", "2", &rid, &amt), 0, "YYYY-MM-DD");
    check("Reserve 30 nights (upper limit) accepted", op_reserve("G2", "102", "2026-12-05", "30", &rid, &amt), 1, NULL);

    /* ---- check-in ---- */
    check("Check-in unknown reservation rejected", op_check_in("5555"), 0, "does not exist");
    check("Check-in with text ID rejected", op_check_in("abc"), 0, "must be a number");
    check("Check-in reservation 1001", op_check_in("1001"), 1, NULL);
    check_true("Room 101 is now Occupied", find_room(101)->status == ST_OCCUPIED);
    check("Second check-in of same reservation rejected", op_check_in("1001"), 0, "already checked in");

    /* ---- discount ---- */
    check("Discount 4% (below range) rejected", op_discount("1001", "4", &before, &after), 0, "not allowed");
    check("Discount 26% (above range) rejected", op_discount("1001", "26", &before, &after), 0, "not allowed");
    check_true("Rejected discount leaves bill unchanged", find_res(1001)->discount_pct == 0.0);
    check("Discount text rejected", op_discount("1001", "ten", &before, &after), 0, "between 5 and 25");
    check("Discount 10% accepted", op_discount("1001", "10", &before, &after), 1, NULL);
    check_true("Bill 150 x1.18 = 177.00 before, 159.30 after discount",
               before > 176.99 && before < 177.01 && after > 159.29 && after < 159.31);

    /* ---- billing / check-out ---- */
    check("Check-out of non-checked-in reservation rejected", op_bill("1002", "", "", "", "", 1, bill, sizeof bill), 0, "not checked in");
    check("Negative minibar amount rejected", op_bill("1001", "3", "0", "0", "-5", 1, bill, sizeof bill), 0, "Minibar");
    check("Provisional bill generated", op_bill("1001", "3", "20", "10", "0", 0, bill, sizeof bill), 1, NULL);
    check("Check-out reservation 1001 (3 nights + 20 + 10)", op_bill("1001", "3", "20", "10", "0", 1, bill, sizeof bill), 1, NULL);
    /* subtotal 150+30 = 180; -10% = 162; +18% VAT = 191.16 */
    check_true("Final bill = (180 - 10%) x 1.18 = 191.16", find_res(1001)->final_bill > 191.15 && find_res(1001)->final_bill < 191.17);
    check_true("Bill text contains VAT line and TOTAL DUE", strstr(bill, "VAT (18%)") && strstr(bill, "TOTAL DUE"));
    check_true("Room 101 is Available again after check-out", find_room(101)->status == ST_AVAILABLE);
    check("Second check-out rejected", op_bill("1001", "", "", "", "", 1, bill, sizeof bill), 0, "already been checked out");
    check("Discount on completed stay rejected", op_discount("1001", "10", &before, &after), 0, "final");

    /* ---- cancel / remove / maintenance ---- */
    check("Cancel checked-in reservation rejected", (op_check_in("1002"), op_cancel("1002", 1)), 0, "already checked in");
    check("Remove Occupied room 102 rejected", op_remove_room("102", 0), 0, "Only Available");
    check("Reserve + cancel room 201", op_reserve("G1", "201", "2027-01-10", "2", &rid, &amt), 1, NULL);
    check("Cancel reservation 1003", op_cancel("1003", 0), 1, NULL);
    check_true("Room 201 returned to Available", find_room(201)->status == ST_AVAILABLE);
    check("Cancel again rejected", op_cancel("1003", 0), 0, "already cancelled");
    check("Put room 201 under maintenance", op_set_maintenance("201", 1), 1, NULL);
    check("Reserve room under maintenance rejected", op_reserve("G1", "201", "2027-01-10", "2", &rid, &amt), 0, "Under Maintenance");
    check("Return room 201 to service", op_set_maintenance("201", 0), 1, NULL);
    check("Remove Available room 201", op_remove_room("201", 0), 1, NULL);
    check_true("Room 201 no longer exists", find_room(201) == NULL);
    check("Remove non-existent room rejected", op_remove_room("201", 0), 0, "does not exist");

    /* ---- report ---- */
    build_report(&rep);
    check_true("Report: 3 rooms total, 1 occupied, revenue 191.16",
               rep.total == 3 && rep.occupied == 1 && rep.revenue > 191.15 && rep.revenue < 191.17);
    check_true("Report: occupancy = 1/3 = 33.3%", rep.occupancy > 33.3 && rep.occupancy < 33.4);
    check_true("Report: most frequent guest is G1 (Alice)", strcmp(rep.top_guest_id, "G1") == 0);

    /* ---- persistence ---- */
    check_true("History holds records of the operations", g_hist_count >= 15);
    {
        int rooms = g_room_count, guests = g_guest_count, res = g_res_count, hist = g_hist_count;
        double fb = find_res(1001)->final_bill;
        check_true("save_all() succeeds", save_all() == 0);
        load_all();
        check_true("Data survives save + reload (rooms/guests/reservations/history)",
                   g_room_count == rooms && g_guest_count == guests && g_res_count == res && g_hist_count == hist);
        check_true("Reloaded final bill and room status are identical",
                   find_res(1001) && find_res(1001)->final_bill == fb && find_room(102)->status == ST_OCCUPIED);
        check("New reservation ID continues after reload (1004)", op_reserve("G1", "101", "2027-02-01", "1", &rid, &amt), 1, NULL);
        check_true("Next reservation ID is 1004", rid == 1004);
    }
    system("echo 'garbage line' >> test_data/rooms.txt");
    check_true("Corrupted line in data file is skipped, no crash", load_all() == 1);
    system("rm -rf test_data");

    printf("\n%d tests run: %d passed, %d failed\n", tc, passed, failed);
    return failed ? 1 : 0;
}
