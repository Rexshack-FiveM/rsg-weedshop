-- From the game's own scripts am_mp_sb_weed_shop.c and fm_content_weed_shop_delivery.c (Money Fronts), except where it says estimate.
Places = {
    door = vector3(-1163.27, -1566.26, 3.43),             -- the door of Smoke on the Water
    outside = vector4(-1163.87, -1565.85, 3.43, 305.7),   -- where somebody who comes out stands
    vans = { -- parking spaces near the shop
        vector4(-1138.06, -1572.18, 3.42, 126.0), vector4(-1142.03, -1574.98, 3.41, 126.0), vector4(-1145.05, -1592.81, 3.39, 306.6), vector4(-1139.93, -1589.21, 3.40, 306.6),
        vector4(-1124.29, -1578.78, 3.39, 306.6), vector4(-1119.95, -1575.55, 3.39, 306.6), vector4(-1124.94, -1562.99, 3.29, 169.0), vector4(-1127.04, -1564.40, 3.29, 169.0),
    },
}
-- The shop inside. It comes with the game; rsg-ipl loads it (its module money_fronts) as the office of the helicopter tours, and this resource
-- changes the furniture for whoever is in the shop.
Room = {
    centre = vector3(-1160.49, -1538.93, -50.0), size = 14.0, -- metres from the centre that still are the shop
    exit = vector3(-1164.40, -1541.34, -50.0), entry = 259.2, -- the way in and out
    seller = vector4(-1162.48, -1538.33, -50.0, 270.0),       -- the man who sells
    sellerModels = { 'ig_raf', 'mp_m_weed_01' },             -- the first one that exists
    laptop = 'm51_laptop_01c',                                -- the owner's laptop: found in the room by its model
    desk = vector3(-1158.10, -1540.50, -49.2),                -- where it is used when it is not found (estimate)
    stock = vector3(-1159.86, -1536.94, -49.2),               -- where the bags are kept
    sets = { on = { 'set_smoke', 'set_smoke_tint' }, off = { 'set_heli', 'set_heli_tint' } },
}
-- Where customers live: in front of the house, and how they stand there. Addresses of the game's own pizza deliveries, also used by rsg-pizza.
Customers = {
    vector4(-1104.74, -1058.75, 1.15, 30.0), vector4(-1022.96, -998.26, 1.15, 210.0), vector4(-951.72, -1078.83, 1.15, 210.0), vector4(-1095.17, -1219.06, 1.68, 300.0),
    vector4(-1031.03, -1621.37, 4.01, 215.0), vector4(-1097.98, -1673.29, 7.40, 125.0), vector4(217.37, -1716.71, 28.29, 305.0), vector4(440.25, -1830.14, 27.36, 135.0),
    vector4(278.55, -1071.37, 28.44, 0.0), vector4(-824.89, -1228.31, 6.33, 50.0), vector4(-286.84, -1060.34, 26.21, 250.0), vector4(-119.31, -1585.72, 33.21, 50.0),
    vector4(-573.12, -442.11, 33.35, 180.0), vector4(-1287.18, -429.52, 33.77, 305.0), vector4(-1011.83, -734.07, 20.53, 40.0), vector4(-1384.41, -975.82, 7.94, 305.0),
    vector4(-1545.17, -529.95, 35.15, 30.0), vector4(-18.95, -68.56, 60.38, 70.0), vector4(127.13, -107.96, 59.72, 160.0), vector4(418.50, -207.31, 58.92, 160.0),
    vector4(340.59, -214.75, 53.23, 70.0), vector4(8.69, -243.42, 46.67, 160.0), vector4(63.53, -261.96, 51.36, 340.0), vector4(-1772.12, -378.55, 45.48, 10.0),
    vector4(430.54, -1558.86, 31.79, 320.0), vector4(101.84, -819.12, 30.32, 340.0), vector4(-742.84, 246.96, 76.34, 205.0), vector4(-768.87, -355.67, 36.34, 335.0),
    vector4(-605.35, -802.55, 24.11, 90.0),
}
CustomerModels = { 'a_f_y_hipster_01', 'a_m_y_hipster_02', 'a_f_y_yoga_01', 'a_m_y_beachvesp_01', 'a_m_m_eastsa_01', 'a_f_y_eastsa_03', 'a_m_y_skater_01', 'a_f_m_beach_01' }
