-- ============================================================
-- ELECTION DAY SURPRISE  --  03 missions
-- Every mission is created INACTIVE with mission-level doctrine at HOLD
-- (mission doctrine overrides side doctrine: RAG rule 1). Units and
-- targets are assigned here at build (RAG rule 7); the ladder decisions
-- in 04 only switch missions on, release weapons and add or drop targets.
-- Each mission is read back: active flag, unit count, target count.
-- ============================================================
local g = function(f) local o, r = pcall(f) if o then return r end return nil end
local S = function(v) if v == nil then return "-" end return tostring(v) end
local C = function(t) local n = 0 if type(t) == "table" then for _ in pairs(t) do n = n + 1 end end return n end
local E = function(tag)
  print("CMO_ERROR|FUNCTION=" .. S(_errfnc_) .. "|NUMBER=" .. S(_errnum_)
     .. "|MESSAGE=" .. S(_errmsg_) .. "|AT=" .. tag)
end
print("=== EDS 03 MISSIONS ===")

local GROUP = {
  ["US_TANKER"] = { "Al Udeid KC-135R #1", "Al Udeid KC-135R #2", "Al Udeid KC-135R #3", "Al Udeid KC-135R #4", "Al Udeid KC-135R #5", "Al Udeid KC-135R #6", "Al Dhafra KC-46A #1", "Al Dhafra KC-46A #2", "Al Dhafra KC-46A #3", "Al Dhafra KC-46A #4", "Prince Sultan KC-135R #1", "Prince Sultan KC-135R #2", "Prince Sultan KC-135R #3", "Prince Sultan KC-135R #4", "Diego Garcia KC-135R #1", "Diego Garcia KC-135R #2", "Diego Garcia KC-135R #3", "Diego Garcia KC-135R #4" },
  ["US_AEW"] = { "Al Udeid E-3G #1", "Al Udeid E-3G #2", "CVW-5 E-2D #1", "CVW-5 E-2D #2", "CVW-7 E-2D #1", "CVW-7 E-2D #2", "CVW-9 E-2D #1", "CVW-9 E-2D #2" },
  ["US_CAP_LAND"] = { "Al Dhafra F-22A #7", "Al Dhafra F-22A #8", "Al Dhafra F-35A CAP #1", "Al Dhafra F-35A CAP #2", "Al Dhafra F-35A CAP #3", "Al Dhafra F-35A CAP #4", "Al Dhafra F-35A CAP #5", "Al Dhafra F-35A CAP #6", "Prince Sultan F-16CM CAP #1", "Prince Sultan F-16CM CAP #2", "Prince Sultan F-16CM CAP #3", "Prince Sultan F-16CM CAP #4", "Prince Sultan F-16CM CAP #5", "Prince Sultan F-16CM CAP #6" },
  ["R1_DEAD"] = { "Al Dhafra F-35A STRIKE #1", "Al Dhafra F-35A STRIKE #2", "Al Dhafra F-35A STRIKE #3", "Al Dhafra F-35A STRIKE #4", "Al Dhafra F-35A STRIKE #5", "Al Dhafra F-35A STRIKE #6", "Al Udeid F-16CM SEAD #1", "Al Udeid F-16CM SEAD #2", "Al Udeid F-16CM SEAD #3", "Al Udeid F-16CM SEAD #4", "Al Udeid F-16CM SEAD #5", "Al Udeid F-16CM SEAD #6", "CVW-5 F/A-18E SEAD #1", "CVW-5 F/A-18E SEAD #2", "CVW-5 VFA-147 F-35C STRIKE #1", "CVW-5 VFA-147 F-35C STRIKE #2", "CVW-5 EA-18G AARGM #1", "CVW-5 EA-18G AARGM #2", "CVW-5 EA-18G ECM", "CVW-7 F/A-18E SEAD #1", "CVW-7 F/A-18E SEAD #2", "CVW-7 EA-18G AARGM #1", "CVW-7 EA-18G AARGM #2", "CVW-7 EA-18G ECM", "CVW-9 F/A-18E SEAD #1", "CVW-9 F/A-18E SEAD #2", "CVW-9 VFA-97 F-35C STRIKE #1", "CVW-9 VFA-97 F-35C STRIKE #2", "CVW-9 EA-18G AARGM #1", "CVW-9 EA-18G AARGM #2", "CVW-9 EA-18G ECM" },
  ["R1_DEEP"] = { "Muwaffaq Salti F-15E JASSM #1", "Muwaffaq Salti F-15E JASSM #2", "Muwaffaq Salti F-15E JASSM #3", "Muwaffaq Salti F-15E JASSM #4", "Muwaffaq Salti F-15E JASSM #5", "Muwaffaq Salti F-15E JASSM #6", "Muwaffaq Salti F-15E JASSM #7", "Muwaffaq Salti F-15E JASSM #8", "Diego Garcia B-2A JASSM #1", "Diego Garcia B-2A JASSM #2" },
  ["R3_ENERGY"] = { "Prince Sultan F-15E GBU-28 #1", "Prince Sultan F-15E GBU-28 #2", "Prince Sultan F-15E GBU-28 #3", "Prince Sultan F-15E GBU-28 #4", "CVW-5 F/A-18F JSOW #1", "CVW-5 F/A-18F JSOW #2", "CVW-5 F/A-18F JSOW #3", "CVW-5 F/A-18F JSOW #4", "CVW-7 F/A-18F JSOW #1", "CVW-7 F/A-18F JSOW #2", "CVW-7 F/A-18F JSOW #3", "CVW-7 F/A-18F JSOW #4", "CVW-9 F/A-18F JSOW #1", "CVW-9 F/A-18F JSOW #2", "CVW-9 F/A-18F JSOW #3", "CVW-9 F/A-18F JSOW #4" },
  ["R7_NUC"] = { "Muwaffaq Salti F-15E NUC #1", "Muwaffaq Salti F-15E NUC #2" },
  ["R1_MOP"] = { "Diego Garcia B-2A MOP #1", "Diego Garcia B-2A MOP #2", "Diego Garcia B-2A MOP #3", "Diego Garcia B-2A MOP #4" },
  ["R1_TLAM"] = { "CG-62 Robert Smalls", "DDG-119 Delbert D. Black", "DDG-116 Thomas Hudner", "DDG-113 John Finn", "DDG-87 Mason", "DDG-88 Preble", "SSN-784 North Dakota", "SSN-774 Virginia" },
  ["CSG_GW_CAP"] = { "CVW-5 F/A-18E CAP #1", "CVW-5 F/A-18E CAP #2", "CVW-5 F/A-18E CAP #3", "CVW-5 F/A-18E CAP #4", "CVW-5 VFA-147 F-35C CAP #1", "CVW-5 VFA-147 F-35C CAP #2" },
  ["R1_NAVAL"] = { "CVW-5 F/A-18E ASuW #1", "CVW-5 F/A-18E ASuW #2", "CVW-7 F/A-18E ASuW #1", "CVW-7 F/A-18E ASuW #2", "CVW-9 F/A-18E ASuW #1", "CVW-9 F/A-18E ASuW #2" },
  ["US_ASW"] = { "CVW-5 MH-60R #1", "CVW-5 MH-60R #2", "CVW-7 MH-60R #1", "CVW-7 MH-60R #2", "CVW-9 MH-60R #1", "CVW-9 MH-60R #2" },
  ["CSG_BUSH_CAP"] = { "CVW-7 F/A-18E CAP #1", "CVW-7 F/A-18E CAP #2", "CVW-7 F/A-18E CAP #3", "CVW-7 F/A-18E CAP #4", "CVW-7 F/A-18E CAP #5", "CVW-7 F/A-18E CAP #6" },
  ["R3_TLAM"] = { "DDG-125 Jack H. Lucas", "DDG-85 McCampbell", "DDG-91 Pinckney" },
  ["CSG_TR_CAP"] = { "CVW-9 F/A-18E CAP #1", "CVW-9 F/A-18E CAP #2", "CVW-9 F/A-18E CAP #3", "CVW-9 F/A-18E CAP #4", "CVW-9 VFA-97 F-35C CAP #1", "CVW-9 VFA-97 F-35C CAP #2" },
  ["ARG_CAP"] = { "31st MEU F-35B CAP #1", "31st MEU F-35B CAP #2", "31st MEU F-35B CAP #3", "31st MEU F-35B CAP #4", "11th MEU F-35B CAP #1", "11th MEU F-35B CAP #2", "13th MEU F-35B CAP #1", "13th MEU F-35B CAP #2" },
  ["R1_COASTAL"] = { "31st MEU F-35B STRIKE #1", "31st MEU F-35B STRIKE #2", "31st MEU F-35B STRIKE #3", "31st MEU F-35B STRIKE #4", "11th MEU F-35B STRIKE #1", "11th MEU F-35B STRIKE #2", "11th MEU F-35B STRIKE #3", "11th MEU F-35B STRIKE #4", "13th MEU F-35B STRIKE #1", "13th MEU F-35B STRIKE #2", "13th MEU F-35B STRIKE #3", "13th MEU F-35B STRIKE #4" },
  ["IR_CAP"] = { "Isfahan F-14AM #1", "Isfahan F-14AM #2", "Isfahan F-14AM #3", "Isfahan F-14AM #4", "Isfahan F-14AM #5", "Isfahan F-14AM #6", "Isfahan F-14AM #7", "Isfahan F-14AM #8", "Tabriz MiG-29A #1", "Tabriz MiG-29A #2", "Tabriz MiG-29A #3", "Tabriz MiG-29A #4", "Tabriz MiG-29A #5", "Tabriz MiG-29A #6" },
  ["R6_FLEET"] = { "Bandar Abbas Su-24MK #1", "Bandar Abbas Su-24MK #2", "Bandar Abbas Su-24MK #3", "Bandar Abbas Su-24MK #4", "Bandar Abbas Su-24MK #5", "Bandar Abbas Su-24MK #6", "Khalij Fars Bn Bandar Abbas", "Khalij Fars Bn Jask", "Khalij Fars Bn Chabahar", "Zolfaghar Basir Bn Minab", "Zolfaghar Basir Bn Kerman", "Hormuz-2 Bn Bandar Abbas", "Abu Mahdi Bn Jask", "Abu Mahdi Bn Bushehr", "Ghader Bn Qeshm", "Ghader Bn Sirik", "Ghader Bn Bandar Lengeh" },
  ["R2_MASS"] = { "Bushehr F-4E #1", "Bushehr F-4E #2", "Bushehr F-4E #3", "Bushehr F-4E #4", "Bushehr F-4E #5", "Bushehr F-4E #6", "Kheibar Shekan Bn Kermanshah", "Kheibar Shekan Bn Tabriz", "Kheibar Shekan Bn Khorramabad", "Kheibar Shekan Bn Isfahan", "Emad-3 Bn Khorramabad", "Emad-3 Bn Shiraz", "Haj Qasem Bn Kermanshah", "Haj Qasem Bn Hamadan", "Fattah-1 Bn Tabriz", "Fattah-1 Bn Isfahan", "Dezful Bn Dezful", "Dezful Bn Ahvaz", "Hoveyzeh Bn Ahvaz", "Hoveyzeh Bn Bushehr", "Shahed-136 Bty Bandar Abbas", "Shahed-136 Bty Jask", "Shahed-136 Bty Bushehr", "Shahed-136 Bty Ahvaz", "Shahed-136 Bty Shiraz", "Shahed-136 Bty Kermanshah", "Shahed-238 Bty Isfahan", "Shahed-238 Bty Kerman" },
  ["R2_LIMITED"] = { "Zolfaghar Bn Bushehr", "Zolfaghar Bn Ahvaz", "Shahed-131 Bty Chabahar", "Shahed-131 Bty Bushehr" },
  ["R4_GCC"] = { "Kermanshah Missile City", "Khorramabad Missile City", "Ghadr-F Bn Shiraz", "Ghadr-F Bn Kerman", "Paveh Bty Bandar Abbas", "Paveh Bty Bushehr", "Shahed-136 Bty Lar", "Shahed-136 Bty Bandar Lengeh" },
  ["R8_ISRAEL"] = { "Khorramshahr-2 Bn Kermanshah", "Khorramshahr-2 Bn Semnan", "Fattah-2 Bn Kermanshah", "Fattah-2 Bn Tabriz", "Ghadr-F Bn Kermanshah", "Hoveyzeh Bn Kermanshah" },
  ["R6_NAVY"] = { "76 Jamaran", "78 Deylaman", "FS 313-01 Shahid Soleimani", "C 110-4 Shahid Bagheri", "441 Makran", "IRGCN Peykaap III #1", "IRGCN Peykaap III #2", "IRGCN Peykaap III #3", "IRGCN Peykaap III #4", "IRGCN Peykaap III #5", "IRGCN Peykaap III #6", "IRGCN Peykaap III #7", "IRGCN Peykaap III #8", "IRGCN Heidar #1", "IRGCN Heidar #2", "IRGCN Heidar #3", "IRGCN Heidar #4", "IRGCN Heidar #5", "IRGCN Heidar #6", "942 Ghadir #1", "942 Ghadir #2", "942 Ghadir #3", "942 Ghadir #4", "901 Taregh" },
  ["IL_CAP"] = { "Nevatim F-35I CAP #1", "Nevatim F-35I CAP #2", "Nevatim F-35I CAP #3", "Nevatim F-35I CAP #4", "Ramon F-16I CAP #1", "Ramon F-16I CAP #2", "Ramon F-16I CAP #3", "Ramon F-16I CAP #4", "Ramat David F-16I CAP #1", "Ramat David F-16I CAP #2", "Ramat David F-16I CAP #3", "Ramat David F-16I CAP #4" },
  ["R1_IAF"] = { "Nevatim F-35I STRIKE #1", "Nevatim F-35I STRIKE #2", "Nevatim F-35I STRIKE #3", "Nevatim F-35I STRIKE #4", "Hatzerim F-15I SDB #1", "Hatzerim F-15I SDB #2", "Hatzerim F-15I SDB #3", "Hatzerim F-15I SDB #4", "Hatzerim F-15I GBU-28 #1", "Hatzerim F-15I GBU-28 #2", "Hatzerim F-15I GBU-28 #3", "Hatzerim F-15I GBU-28 #4" },
  ["IL_AEW"] = { "Nevatim G550 Oron" },
  ["R3_IAF"] = { "Hatzerim F-15I ENERGY #1", "Hatzerim F-15I ENERGY #2", "Hatzerim F-15I ENERGY #3", "Hatzerim F-15I ENERGY #4" },
  ["R9_JERICHO"] = { "Jericho 3 Plt Sdot Micha A", "Jericho 3 Plt Sdot Micha B" },
  ["SUB:R1 DEAD AL DHAFRA"] = { "Al Dhafra F-35A STRIKE #1", "Al Dhafra F-35A STRIKE #2", "Al Dhafra F-35A STRIKE #3", "Al Dhafra F-35A STRIKE #4", "Al Dhafra F-35A STRIKE #5", "Al Dhafra F-35A STRIKE #6" },
  ["SUB:R1 DEAD AL UDEID"] = { "Al Udeid F-16CM SEAD #1", "Al Udeid F-16CM SEAD #2", "Al Udeid F-16CM SEAD #3", "Al Udeid F-16CM SEAD #4", "Al Udeid F-16CM SEAD #5", "Al Udeid F-16CM SEAD #6" },
  ["SUB:R1 DEAD CVW-5"] = { "CVW-5 F/A-18E SEAD #1", "CVW-5 F/A-18E SEAD #2", "CVW-5 VFA-147 F-35C STRIKE #1", "CVW-5 VFA-147 F-35C STRIKE #2", "CVW-5 EA-18G AARGM #1", "CVW-5 EA-18G AARGM #2" },
  ["SUB:R1 DEAD CVW-7"] = { "CVW-7 F/A-18E SEAD #1", "CVW-7 F/A-18E SEAD #2", "CVW-7 EA-18G AARGM #1", "CVW-7 EA-18G AARGM #2" },
  ["SUB:R1 DEAD CVW-9"] = { "CVW-9 F/A-18E SEAD #1", "CVW-9 F/A-18E SEAD #2", "CVW-9 VFA-97 F-35C STRIKE #1", "CVW-9 VFA-97 F-35C STRIKE #2", "CVW-9 EA-18G AARGM #1", "CVW-9 EA-18G AARGM #2" },
  ["SUB:R1 NAVAL CVW-5"] = { "CVW-5 F/A-18E ASuW #1", "CVW-5 F/A-18E ASuW #2" },
  ["SUB:R1 NAVAL CVW-7"] = { "CVW-7 F/A-18E ASuW #1", "CVW-7 F/A-18E ASuW #2" },
  ["SUB:R1 NAVAL CVW-9"] = { "CVW-9 F/A-18E ASuW #1", "CVW-9 F/A-18E ASuW #2" },
  ["SUB:R1 COASTAL 31ST MEU"] = { "31st MEU F-35B STRIKE #1", "31st MEU F-35B STRIKE #2", "31st MEU F-35B STRIKE #3", "31st MEU F-35B STRIKE #4" },
  ["SUB:R1 COASTAL 11TH MEU"] = { "11th MEU F-35B STRIKE #1", "11th MEU F-35B STRIKE #2", "11th MEU F-35B STRIKE #3", "11th MEU F-35B STRIKE #4" },
  ["SUB:R1 COASTAL 13TH MEU"] = { "13th MEU F-35B STRIKE #1", "13th MEU F-35B STRIKE #2", "13th MEU F-35B STRIKE #3", "13th MEU F-35B STRIKE #4" },
  ["SUB:R1 DEEP STRIKE F-15E"] = { "Muwaffaq Salti F-15E JASSM #1", "Muwaffaq Salti F-15E JASSM #2", "Muwaffaq Salti F-15E JASSM #3", "Muwaffaq Salti F-15E JASSM #4", "Muwaffaq Salti F-15E JASSM #5", "Muwaffaq Salti F-15E JASSM #6", "Muwaffaq Salti F-15E JASSM #7", "Muwaffaq Salti F-15E JASSM #8" },
  ["SUB:R1 DEEP STRIKE B-2"] = { "Diego Garcia B-2A JASSM #1", "Diego Garcia B-2A JASSM #2" },
  ["SUB:R3 ENERGY F-15E"] = { "Prince Sultan F-15E GBU-28 #1", "Prince Sultan F-15E GBU-28 #2", "Prince Sultan F-15E GBU-28 #3", "Prince Sultan F-15E GBU-28 #4" },
  ["SUB:R3 ENERGY CVW-5"] = { "CVW-5 F/A-18F JSOW #1", "CVW-5 F/A-18F JSOW #2", "CVW-5 F/A-18F JSOW #3", "CVW-5 F/A-18F JSOW #4" },
  ["SUB:R3 ENERGY CVW-7"] = { "CVW-7 F/A-18F JSOW #1", "CVW-7 F/A-18F JSOW #2", "CVW-7 F/A-18F JSOW #3", "CVW-7 F/A-18F JSOW #4" },
  ["SUB:R3 ENERGY CVW-9"] = { "CVW-9 F/A-18F JSOW #1", "CVW-9 F/A-18F JSOW #2", "CVW-9 F/A-18F JSOW #3", "CVW-9 F/A-18F JSOW #4" },
  ["SUB:R1 IAF F-35I"] = { "Nevatim F-35I STRIKE #1", "Nevatim F-35I STRIKE #2", "Nevatim F-35I STRIKE #3", "Nevatim F-35I STRIKE #4" },
  ["SUB:R1 IAF F-15I SDB"] = { "Hatzerim F-15I SDB #1", "Hatzerim F-15I SDB #2", "Hatzerim F-15I SDB #3", "Hatzerim F-15I SDB #4" },
  ["SUB:R1 IAF F-15I GBU-28"] = { "Hatzerim F-15I GBU-28 #1", "Hatzerim F-15I GBU-28 #2", "Hatzerim F-15I GBU-28 #3", "Hatzerim F-15I GBU-28 #4" },
  ["SUB:R2 SALVO GULF BASES"] = { "Kheibar Shekan Bn Kermanshah", "Kheibar Shekan Bn Tabriz", "Kheibar Shekan Bn Khorramabad", "Kheibar Shekan Bn Isfahan", "Emad-3 Bn Khorramabad", "Emad-3 Bn Shiraz", "Haj Qasem Bn Kermanshah", "Haj Qasem Bn Hamadan", "Fattah-1 Bn Tabriz", "Fattah-1 Bn Isfahan", "Dezful Bn Dezful", "Dezful Bn Ahvaz", "Hoveyzeh Bn Ahvaz", "Hoveyzeh Bn Bushehr", "Shahed-136 Bty Bandar Abbas", "Shahed-136 Bty Jask", "Shahed-136 Bty Bushehr", "Shahed-136 Bty Ahvaz", "Shahed-136 Bty Shiraz", "Shahed-136 Bty Kermanshah", "Shahed-238 Bty Isfahan", "Shahed-238 Bty Kerman" },
  ["SUB:R2 F-4E STRIKE"] = { "Bushehr F-4E #1", "Bushehr F-4E #2", "Bushehr F-4E #3", "Bushehr F-4E #4", "Bushehr F-4E #5", "Bushehr F-4E #6" },
  ["SUB:R6 FLEET STRIKE"] = { "Khalij Fars Bn Bandar Abbas", "Khalij Fars Bn Jask", "Khalij Fars Bn Chabahar", "Zolfaghar Basir Bn Minab", "Zolfaghar Basir Bn Kerman", "Hormuz-2 Bn Bandar Abbas", "Abu Mahdi Bn Jask", "Abu Mahdi Bn Bushehr", "Ghader Bn Qeshm", "Ghader Bn Sirik", "Ghader Bn Bandar Lengeh" },
  ["SUB:R6 SU-24 STRIKE"] = { "Bandar Abbas Su-24MK #1", "Bandar Abbas Su-24MK #2", "Bandar Abbas Su-24MK #3", "Bandar Abbas Su-24MK #4", "Bandar Abbas Su-24MK #5", "Bandar Abbas Su-24MK #6" },
  ["SUB:R3 IAF ENERGY STRIKE"] = { "Hatzerim F-15I ENERGY #1", "Hatzerim F-15I ENERGY #2", "Hatzerim F-15I ENERGY #3", "Hatzerim F-15I ENERGY #4" },
  ["SUB:US OCA SOUTH"] = { "Al Dhafra F-22A #1", "Al Dhafra F-22A #2", "Al Dhafra F-22A #3", "Al Dhafra F-22A #4", "Al Dhafra F-22A #5", "Al Dhafra F-22A #6" },
  ["SUB:US OCA NORTH"] = { "Ahmed Al Jaber F-16CM CAP #1", "Ahmed Al Jaber F-16CM CAP #2", "Ahmed Al Jaber F-16CM CAP #3", "Ahmed Al Jaber F-16CM CAP #4", "Ahmed Al Jaber F-16CM CAP #5", "Ahmed Al Jaber F-16CM CAP #6" },
  ["SUB:US ASUW HORMUZ"] = { "Al Udeid MQ-9A #1", "Al Udeid MQ-9A #2", "Al Dhafra MQ-9A #1", "Al Dhafra MQ-9A #2", "Al Dhafra MQ-9A #3", "Al Dhafra MQ-9A #4", "31st MEU AH-1Z #1", "31st MEU AH-1Z #2" },
  ["SUB:CSG STANDOFF JAMMING"] = { "CVW-5 EA-18G ECM", "CVW-7 EA-18G ECM", "CVW-9 EA-18G ECM" },
  ["HOUTHI_RS"] = { "Toofan Bn Dhamar", "Wa'id-2 Bty Sanaa", "Hatem-2 Bn Hodeidah" },
  ["HOUTHI_SA"] = { "Burkan-3 Bn Saada", "Burkan-3 Bn Sanaa", "Quds-4 Bty Hajjah", "Wa'id-2 Bty Saada" },
  ["HZ_BARRAGE"] = { "M-600 Bn Bekaa North", "M-600 Bn Bekaa South", "Zelzal-2 Bn Hermel", "Fajr-5 Bty Nabatieh", "Fajr-5 Bty Tyre", "Burkan-1 Bn Bint Jbeil", "Wa'id-1 Bty Baalbek" },
  ["IM_STRIKE"] = { "Wa'id-2 Bty Jurf al-Sakhar", "Wa'id-2 Bty Al-Qaim", "Wa'id-1 Bty Diyala", "Burkan-1 Bn Basra" },
}
local TARGET = {
  ["US_BASES"] = { "Al Udeid AB", "Al Dhafra AB", "Prince Sultan AB", "Ali Al Salem AB", "Ahmed Al Jaber AB", "Muwaffaq Salti AB", "CENTCOM Forward HQ", "NSA Bahrain 5th Fleet HQ", "NSA Bahrain Port", "Camp Arifjan HQ", "Camp Buehring", "Patriot Al Udeid", "Patriot Al Dhafra", "Patriot Prince Sultan", "Patriot Ali Al Salem", "Patriot Camp Arifjan", "Patriot Muwaffaq Salti", "Patriot NSA Bahrain", "THAAD Prince Sultan", "RADR Team Al Udeid", "RADR Team Al Dhafra", "RADR Team Prince Sultan", "RADR Team Ali Al Salem", "RADR Team Muwaffaq Salti" },
  ["US_BASES_LIMITED"] = { "Al Udeid AB", "Ali Al Salem AB", "NSA Bahrain 5th Fleet HQ" },
  ["MILITIA_TGTS"] = { "Ali Al Salem AB", "Ahmed Al Jaber AB", "Muwaffaq Salti AB", "Camp Arifjan HQ", "Camp Buehring" },
  ["ISRAEL_MIL"] = { "THAAD Nevatim (US Army)", "Nevatim AB", "Hatzerim AB", "Ramon AB", "Tel Nof AB", "Ramat David AB", "Arrow 3 Palmachim", "Arrow 3 Negev", "David's Sling Center", "David's Sling North", "Iron Dome Tel Aviv North", "Iron Dome Tel Aviv South", "Iron Dome Haifa", "Iron Dome Beersheba", "Iron Dome Galilee", "Patriot Israel Center", "Kirya IDF HQ Tel Aviv" },
  ["FLEET_CVN"] = { "CVN-73 George Washington", "CVN-77 George H.W. Bush", "CVN-71 Theodore Roosevelt" },
  ["FLEET_ESCORTS"] = { "CG-62 Robert Smalls", "DDG-119 Delbert D. Black", "DDG-116 Thomas Hudner", "DDG-113 John Finn", "DDG-87 Mason", "DDG-88 Preble", "DDG-125 Jack H. Lucas", "DDG-85 McCampbell", "DDG-91 Pinckney", "LPD-28 Fort Lauderdale", "DDG-79 Oscar Austin", "LPD-29 Richard M. McCool Jr.", "DDG-103 Truxtun", "DDG-81 Winston S. Churchill", "T-AO 205 John Lewis" },
  ["FLEET_DECKS"] = { "LHA-7 Tripoli", "LHD-4 Boxer", "LHD-8 Makin Island" },
  ["RED_SEA"] = { "DDG-72 Mahan", "DDG-51 Arleigh Burke" },
  ["IRAN_AIRBASES"] = { "Isfahan 8th TFB", "Hamadan 3rd TFB", "Tabriz 2nd TFB", "Bushehr 6th TFB", "Bandar Abbas 9th TFB", "Shiraz 7th TFB", "Dezful 4th TFB" },
  ["NUKE_SITES"] = { "Pickaxe Mountain Portal North", "Pickaxe Mountain Portal South", "Natanz FEP", "Fordow FFEP", "Isfahan UCF" },
  ["PICKAXE"] = { "Pickaxe Mountain Portal North", "Pickaxe Mountain Portal South" },
  ["MISSILE_FORCE"] = { "IRGC HQ Tehran", "Khatam al-Anbiya Central HQ", "IRGC Aerospace Force HQ", "Kheibar Shekan Bn Kermanshah", "Kheibar Shekan Bn Tabriz", "Emad-3 Bn Khorramabad", "Fattah-1 Bn Tabriz", "Kermanshah Missile City", "Khorramabad Missile City", "Missile Storage Kermanshah", "Missile Storage Khorramabad", "Missile Storage Shiraz" },
  ["IRGC_C2"] = { "IRGC HQ Tehran", "Khatam al-Anbiya Central HQ", "IRGC Aerospace Force HQ", "Najm-802 Radar Bandar Abbas", "Najm-802 Radar Bushehr", "Ghadir OTH Radar Garmsar", "Rezonans Radar Tehran", "Bandar Abbas Naval Base", "Bandar Abbas Sub Pens" },
  ["TEHRAN"] = { "IRGC HQ Tehran", "Khatam al-Anbiya Central HQ", "IRGC Aerospace Force HQ", "Tehran Government District", "Tehran Center", "Tehran Grid Node" },
  ["COUNTERFORCE"] = { "Kermanshah Missile City", "Khorramabad Missile City" },
  ["COASTAL_ASHM"] = { "Khalij Fars Bn Bandar Abbas", "Khalij Fars Bn Jask", "Khalij Fars Bn Chabahar", "Zolfaghar Basir Bn Minab", "Zolfaghar Basir Bn Kerman", "Hormuz-2 Bn Bandar Abbas", "Abu Mahdi Bn Jask", "Abu Mahdi Bn Bushehr", "Ghader Bn Qeshm", "Ghader Bn Sirik", "Ghader Bn Bandar Lengeh" },
  ["AIR_DEFENSE"] = { "Bavar-373 Tehran", "Bavar-373 Isfahan", "Bavar-373 Bushehr", "S-300PMU2 Natanz", "S-300PMU2 Fordow", "Khordad-15 Bandar Abbas", "Khordad-15 Ahvaz", "Khordad-15 Kermanshah", "Khordad-3 Bn Tabriz", "Khordad-3 Bn Shiraz", "Najm-802 Radar Bandar Abbas", "Najm-802 Radar Bushehr", "Ghadir OTH Radar Garmsar", "Rezonans Radar Tehran" },
  ["IRAN_ENERGY"] = { "Kharg Island Tanks North", "Kharg Island Tanks South", "Kharg Island Terminal", "Abadan Refinery", "Bandar Abbas Refinery", "Isfahan Refinery", "South Pars Gas Complex", "Damavand Power Plant", "Bandar Abbas Power Plant", "Tehran Grid Node" },
  ["KHARG"] = { "Kharg Island Tanks North", "Kharg Island Tanks South", "Kharg Island Terminal" },
  ["IRAN_NAVY"] = { "76 Jamaran", "78 Deylaman", "FS 313-01 Shahid Soleimani", "C 110-4 Shahid Bagheri", "441 Makran" },
  ["HOUTHI_ISRAEL"] = { "Ramon AB", "Eilat Port" },
  ["ISRAEL_NORTH"] = { "Ramat David AB", "David's Sling North", "Iron Dome Tel Aviv North", "Iron Dome Haifa", "Iron Dome Galilee", "Orot Rabin Power Station", "Haifa Bazan Refinery", "Northern Command HQ Safed" },
  ["ISRAEL_CITY"] = { "Kirya IDF HQ Tel Aviv", "Tel Aviv Center", "Reading Power Station", "Orot Rabin Power Station", "Haifa Bazan Refinery", "Sorek Desalination" },
  ["GCC_OIL"] = { "Abqaiq Processing Plant", "Abqaiq Tank Farm", "Ras Tanura Refinery", "Ras Tanura Terminal", "Juaymah Terminal", "East-West Pipeline PS-1", "East-West Pipeline PS-3", "Khurais Field", "Shaybah Field", "Ruwais Refinery", "Fujairah Terminal", "Mina al-Ahmadi Refinery", "Sitra Refinery", "Ras Laffan LNG" },
  ["GCC_WATER"] = { "Ras Al-Khair Power and Desal", "Ras Al-Khair Desal Intake", "Jubail Power and Desal", "Jubail Desal Intake", "Jebel Ali Power and Desal", "Jebel Ali Desal Intake", "Taweelah Power and Desal", "Taweelah Desal Intake", "Ras Abu Fontas Power and Desal", "Ras Abu Fontas Desal Intake", "Az-Zour Power and Desal", "Az-Zour Desal Intake", "Al Hidd Power and Desal", "Al Hidd Desal Intake" },
  ["GCC_POWER"] = { "Riyadh PP9 Power Plant", "Riyadh Grid Node North", "Riyadh Grid Node South", "Dubai Grid Node", "Abu Dhabi Grid Node", "Kuwait Grid Node", "Doha Grid Node" },
  ["IRGCN_BOATS"] = { "IRGCN Peykaap III #1", "IRGCN Peykaap III #2", "IRGCN Peykaap III #3", "IRGCN Peykaap III #4", "IRGCN Peykaap III #5", "IRGCN Peykaap III #6", "IRGCN Peykaap III #7", "IRGCN Peykaap III #8", "IRGCN Heidar #1", "IRGCN Heidar #2", "IRGCN Heidar #3", "IRGCN Heidar #4", "IRGCN Heidar #5", "IRGCN Heidar #6" },
  ["DEEP_AD"] = { "Bavar-373 Tehran", "Bavar-373 Isfahan", "S-300PMU2 Natanz", "S-300PMU2 Fordow", "Khordad-15 Ahvaz", "Khordad-15 Kermanshah", "Khordad-3 Bn Tabriz", "Isfahan 8th TFB", "Hamadan 3rd TFB", "Tabriz 2nd TFB", "Dezful 4th TFB" },
  ["HOUTHI_SAUDI"] = { "Shoaiba Power and Desal", "Shoaiba Desal Intake", "Jizan Refinery", "Jeddah North Bulk Plant", "Jeddah Grid Node" },
}

-- Reach: a strike group only gets targets inside FRAC x its loadout radius (radius from
-- the DB3000 v515 loadout, great-circle from its base; see EDS_DBID_AUDIT.md)
local REACH = {
  ["R1 DEAD AL DHAFRA"] = { ["Bandar Abbas 9th TFB"] = true, ["Bavar-373 Bushehr"] = true, ["Bushehr 6th TFB"] = true, ["Khordad-15 Bandar Abbas"] = true, ["Khordad-3 Bn Shiraz"] = true, ["Najm-802 Radar Bandar Abbas"] = true, ["Najm-802 Radar Bushehr"] = true, ["Shiraz 7th TFB"] = true },
  ["R1 DEAD AL UDEID"] = { ["Bavar-373 Bushehr"] = true, ["Bushehr 6th TFB"] = true, ["Najm-802 Radar Bushehr"] = true },
  ["R1 DEAD CVW-5"] = { ["Bandar Abbas 9th TFB"] = true, ["Khordad-15 Bandar Abbas"] = true, ["Najm-802 Radar Bandar Abbas"] = true },
  ["R1 DEAD CVW-7"] = { ["Bandar Abbas 9th TFB"] = true, ["Khordad-15 Bandar Abbas"] = true, ["Najm-802 Radar Bandar Abbas"] = true },
  ["R1 DEAD CVW-9"] = { ["Bandar Abbas 9th TFB"] = true, ["Khordad-15 Bandar Abbas"] = true, ["Najm-802 Radar Bandar Abbas"] = true },
  ["R1 NAVAL CVW-5"] = { ["441 Makran"] = true, ["76 Jamaran"] = true, ["78 Deylaman"] = true, ["C 110-4 Shahid Bagheri"] = true, ["FS 313-01 Shahid Soleimani"] = true },
  ["R1 NAVAL CVW-7"] = { ["441 Makran"] = true, ["76 Jamaran"] = true, ["78 Deylaman"] = true, ["C 110-4 Shahid Bagheri"] = true, ["FS 313-01 Shahid Soleimani"] = true },
  ["R1 NAVAL CVW-9"] = { ["441 Makran"] = true, ["76 Jamaran"] = true, ["78 Deylaman"] = true, ["C 110-4 Shahid Bagheri"] = true },
  ["R1 COASTAL 31ST MEU"] = { ["Abu Mahdi Bn Jask"] = true, ["Ghader Bn Bandar Lengeh"] = true, ["Ghader Bn Qeshm"] = true, ["Ghader Bn Sirik"] = true, ["Hormuz-2 Bn Bandar Abbas"] = true, ["Khalij Fars Bn Bandar Abbas"] = true, ["Khalij Fars Bn Chabahar"] = true, ["Khalij Fars Bn Jask"] = true, ["Zolfaghar Basir Bn Minab"] = true },
  ["R1 COASTAL 11TH MEU"] = { ["Abu Mahdi Bn Bushehr"] = true, ["Ghader Bn Bandar Lengeh"] = true, ["Ghader Bn Qeshm"] = true },
  ["R1 COASTAL 13TH MEU"] = { ["Abu Mahdi Bn Jask"] = true, ["Ghader Bn Qeshm"] = true, ["Ghader Bn Sirik"] = true, ["Hormuz-2 Bn Bandar Abbas"] = true, ["Khalij Fars Bn Bandar Abbas"] = true, ["Khalij Fars Bn Chabahar"] = true, ["Khalij Fars Bn Jask"] = true, ["Zolfaghar Basir Bn Minab"] = true },
  ["R1 DEEP STRIKE F-15E"] = { ["Emad-3 Bn Khorramabad"] = true, ["Fattah-1 Bn Tabriz"] = true, ["Kermanshah Missile City"] = true, ["Kheibar Shekan Bn Kermanshah"] = true, ["Kheibar Shekan Bn Tabriz"] = true, ["Khorramabad Missile City"] = true, ["Missile Storage Kermanshah"] = true, ["Missile Storage Khorramabad"] = true },
  ["R3 ENERGY F-15E"] = { ["Abadan Refinery"] = true, ["Bandar Abbas Power Plant"] = true, ["Bandar Abbas Refinery"] = true, ["Isfahan Refinery"] = true, ["Kharg Island Tanks North"] = true, ["Kharg Island Tanks South"] = true, ["Kharg Island Terminal"] = true, ["South Pars Gas Complex"] = true },
  ["R3 ENERGY CVW-5"] = { ["Bandar Abbas Power Plant"] = true, ["Bandar Abbas Refinery"] = true },
  ["R3 ENERGY CVW-7"] = { ["Bandar Abbas Power Plant"] = true, ["Bandar Abbas Refinery"] = true },
  ["R3 ENERGY CVW-9"] = { ["Bandar Abbas Power Plant"] = true, ["Bandar Abbas Refinery"] = true },
  ["R1 IAF F-35I"] = { ["Emad-3 Bn Khorramabad"] = true, ["Fattah-1 Bn Tabriz"] = true, ["Kermanshah Missile City"] = true, ["Kheibar Shekan Bn Kermanshah"] = true, ["Kheibar Shekan Bn Tabriz"] = true, ["Khordad-15 Ahvaz"] = true, ["Khordad-15 Kermanshah"] = true, ["Khordad-3 Bn Tabriz"] = true, ["Khorramabad Missile City"] = true, ["Missile Storage Kermanshah"] = true, ["Missile Storage Khorramabad"] = true },
  ["R1 IAF F-15I SDB"] = { ["Bavar-373 Bushehr"] = true, ["Bavar-373 Isfahan"] = true, ["Bavar-373 Tehran"] = true, ["Emad-3 Bn Khorramabad"] = true, ["Fattah-1 Bn Tabriz"] = true, ["IRGC Aerospace Force HQ"] = true, ["IRGC HQ Tehran"] = true, ["Kermanshah Missile City"] = true, ["Khatam al-Anbiya Central HQ"] = true, ["Kheibar Shekan Bn Kermanshah"] = true, ["Kheibar Shekan Bn Tabriz"] = true, ["Khordad-15 Ahvaz"] = true, ["Khordad-15 Kermanshah"] = true, ["Khordad-3 Bn Tabriz"] = true, ["Khorramabad Missile City"] = true, ["Missile Storage Kermanshah"] = true, ["Missile Storage Khorramabad"] = true, ["Najm-802 Radar Bushehr"] = true, ["Rezonans Radar Tehran"] = true, ["S-300PMU2 Fordow"] = true, ["S-300PMU2 Natanz"] = true },
  ["R1 IAF F-15I GBU-28"] = { ["Kermanshah Missile City"] = true, ["Kheibar Shekan Bn Kermanshah"] = true, ["Khordad-15 Kermanshah"] = true, ["Missile Storage Kermanshah"] = true },
  ["R2 F-4E STRIKE"] = { ["Ahmed Al Jaber AB"] = true, ["Al Udeid AB"] = true, ["Ali Al Salem AB"] = true, ["CENTCOM Forward HQ"] = true, ["Camp Arifjan HQ"] = true, ["Camp Buehring"] = true, ["NSA Bahrain 5th Fleet HQ"] = true, ["NSA Bahrain Port"] = true, ["Patriot Al Udeid"] = true, ["Patriot Ali Al Salem"] = true, ["Patriot Camp Arifjan"] = true, ["Patriot NSA Bahrain"] = true, ["RADR Team Al Udeid"] = true, ["RADR Team Ali Al Salem"] = true },
  ["R6 SU-24 STRIKE"] = { ["CG-62 Robert Smalls"] = true, ["CVN-71 Theodore Roosevelt"] = true, ["CVN-73 George Washington"] = true, ["CVN-77 George H.W. Bush"] = true, ["DDG-103 Truxtun"] = true, ["DDG-113 John Finn"] = true, ["DDG-116 Thomas Hudner"] = true, ["DDG-119 Delbert D. Black"] = true, ["DDG-125 Jack H. Lucas"] = true, ["DDG-79 Oscar Austin"] = true, ["DDG-81 Winston S. Churchill"] = true, ["DDG-85 McCampbell"] = true, ["DDG-87 Mason"] = true, ["DDG-88 Preble"] = true, ["DDG-91 Pinckney"] = true, ["LHA-7 Tripoli"] = true, ["LHD-4 Boxer"] = true, ["LHD-8 Makin Island"] = true, ["LPD-28 Fort Lauderdale"] = true, ["LPD-29 Richard M. McCool Jr."] = true, ["T-AO 205 John Lewis"] = true },
  ["R3 IAF ENERGY STRIKE"] = { ["Abadan Refinery"] = true, ["Kharg Island Tanks North"] = true, ["Kharg Island Tanks South"] = true, ["Kharg Island Terminal"] = true },
}
local HOLD = { weapon_control_status_air = 2, weapon_control_status_surface = 2,
               weapon_control_status_subsurface = 2, weapon_control_status_land = 2 }
local function box(p) return { p .. "_NW", p .. "_NE", p .. "_SE", p .. "_SW" } end

-- side, name, type, options, unit group (+ optional name filter), target groups
local M = {
  { "United States", "US BARCAP GULF",       "Patrol",  { type = "AAW", zone = box("US_CAP_GULF") },  "US_CAP_LAND" },
  { "United States", "US AEW GULF",          "Support", { zone = box("US_AEW_GULF") },  "US_AEW", "E-3G" },
  { "United States", "CSG AEW",              "Support", { zone = box("US_AEW_CSG") },   "US_AEW", "E-2D" },
  { "United States", "US TANKER TRACK",      "Support", { zone = box("US_TANK_GULF") }, "US_TANKER" },
  { "United States", "CSG GW CAP",           "Patrol",  { type = "AAW", zone = box("US_CAP_GW") },   "CSG_GW_CAP" },
  { "United States", "CSG BUSH CAP",         "Patrol",  { type = "AAW", zone = box("US_CAP_BUSH") }, "CSG_BUSH_CAP" },
  { "United States", "CSG TR CAP",           "Patrol",  { type = "AAW", zone = box("US_CAP_TR") },   "CSG_TR_CAP" },
  { "United States", "ARG CAP",              "Patrol",  { type = "AAW", zone = box("US_CAP_ARG") },  "ARG_CAP" },
  { "United States", "US ASW SCREEN",        "Patrol",  { type = "ASW", zone = box("US_ASW") },      "US_ASW" },
  { "United States", "R1 MOP NUCLEAR SITES", "Strike",  { type = "land" }, "R1_MOP",     nil, { "NUKE_SITES" } },
  { "United States", "R1 DEEP STRIKE F-15E", "Strike", { type = "land" }, "SUB:R1 DEEP STRIKE F-15E", nil, { "MISSILE_FORCE" } },
  { "United States", "R1 DEEP STRIKE B-2", "Strike", { type = "land" }, "SUB:R1 DEEP STRIKE B-2", nil, { "MISSILE_FORCE" } },
  { "United States", "R1 DEAD AL DHAFRA", "Strike", { type = "land" }, "SUB:R1 DEAD AL DHAFRA", nil, { "AIR_DEFENSE", "IRAN_AIRBASES" } },
  { "United States", "R1 DEAD AL UDEID", "Strike", { type = "land" }, "SUB:R1 DEAD AL UDEID", nil, { "AIR_DEFENSE", "IRAN_AIRBASES" } },
  { "United States", "R1 DEAD CVW-5", "Strike", { type = "land" }, "SUB:R1 DEAD CVW-5", nil, { "AIR_DEFENSE", "IRAN_AIRBASES" } },
  { "United States", "R1 DEAD CVW-7", "Strike", { type = "land" }, "SUB:R1 DEAD CVW-7", nil, { "AIR_DEFENSE", "IRAN_AIRBASES" } },
  { "United States", "R1 DEAD CVW-9", "Strike", { type = "land" }, "SUB:R1 DEAD CVW-9", nil, { "AIR_DEFENSE", "IRAN_AIRBASES" } },
  { "United States", "R1 TLAM",              "Strike",  { type = "land" }, "R1_TLAM",    nil, { "IRGC_C2" } },
  { "United States", "R1 NAVAL CVW-5", "Strike", { type = "sea" }, "SUB:R1 NAVAL CVW-5", nil, { "IRAN_NAVY" } },
  { "United States", "R1 NAVAL CVW-7", "Strike", { type = "sea" }, "SUB:R1 NAVAL CVW-7", nil, { "IRAN_NAVY" } },
  { "United States", "R1 NAVAL CVW-9", "Strike", { type = "sea" }, "SUB:R1 NAVAL CVW-9", nil, { "IRAN_NAVY" } },
  { "United States", "R1 COASTAL 31ST MEU", "Strike", { type = "land" }, "SUB:R1 COASTAL 31ST MEU", nil, { "COASTAL_ASHM" } },
  { "United States", "R1 COASTAL 11TH MEU", "Strike", { type = "land" }, "SUB:R1 COASTAL 11TH MEU", nil, { "COASTAL_ASHM" } },
  { "United States", "R1 COASTAL 13TH MEU", "Strike", { type = "land" }, "SUB:R1 COASTAL 13TH MEU", nil, { "COASTAL_ASHM" } },
  { "United States", "R3 ENERGY F-15E", "Strike", { type = "land" }, "SUB:R3 ENERGY F-15E", nil, { "IRAN_ENERGY" } },
  { "United States", "R3 ENERGY CVW-5", "Strike", { type = "land" }, "SUB:R3 ENERGY CVW-5", nil, { "IRAN_ENERGY" } },
  { "United States", "R3 ENERGY CVW-7", "Strike", { type = "land" }, "SUB:R3 ENERGY CVW-7", nil, { "IRAN_ENERGY" } },
  { "United States", "R3 ENERGY CVW-9", "Strike", { type = "land" }, "SUB:R3 ENERGY CVW-9", nil, { "IRAN_ENERGY" } },
  { "United States", "R3 TLAM ENERGY",       "Strike",  { type = "land" }, "R3_TLAM",    nil, { "IRAN_ENERGY" } },
  { "United States", "R7 NUCLEAR RELEASE",   "Strike",  { type = "land" }, "R7_NUC" },
  { "Iran",          "IR AIR DEFENCE CAP",   "Patrol",  { type = "AAW", zone = box("IR_CAP") }, "IR_CAP" },
  { "Iran", "R2 SALVO GULF BASES", "Strike", { type = "land" }, "SUB:R2 SALVO GULF BASES", nil, { "US_BASES", "ISRAEL_MIL" } },
  { "Iran", "R2 F-4E STRIKE", "Strike", { type = "land" }, "SUB:R2 F-4E STRIKE", nil, { "US_BASES", "ISRAEL_MIL" } },
  { "Iran",          "R2 LIMITED SALVO",     "Strike",  { type = "land" }, "R2_LIMITED", nil, { "US_BASES_LIMITED" } },
  { "Iran",          "R4 BREAK THE GCC",     "Strike",  { type = "land" }, "R4_GCC",     nil, { "GCC_OIL" } },
  { "Iran", "R6 FLEET STRIKE", "Strike", { type = "sea" }, "SUB:R6 FLEET STRIKE", nil, { "FLEET_CVN" } },
  { "Iran", "R6 SU-24 STRIKE", "Strike", { type = "sea" }, "SUB:R6 SU-24 STRIKE", nil, { "FLEET_CVN" } },
  { "Iran",          "R8 STRIKE ISRAEL",     "Strike",  { type = "land" }, "R8_ISRAEL",  nil, { "ISRAEL_MIL" } },
  { "Israel",        "IAF CAP",              "Patrol",  { type = "AAW", zone = box("IL_CAP") }, "IL_CAP" },
  { "Israel",        "IAF AEW",              "Support", { zone = box("IL_AEW") }, "IL_AEW" },
  { "Israel", "R1 IAF F-35I", "Strike", { type = "land" }, "SUB:R1 IAF F-35I", nil, { "AIR_DEFENSE", "MISSILE_FORCE" } },
  { "Israel", "R1 IAF F-15I SDB", "Strike", { type = "land" }, "SUB:R1 IAF F-15I SDB", nil, { "AIR_DEFENSE", "MISSILE_FORCE" } },
  { "Israel", "R1 IAF F-15I GBU-28", "Strike", { type = "land" }, "SUB:R1 IAF F-15I GBU-28", nil, { "AIR_DEFENSE", "MISSILE_FORCE" } },
  { "Israel", "R3 IAF ENERGY STRIKE", "Strike", { type = "land" }, "SUB:R3 IAF ENERGY STRIKE", nil, { "IRAN_ENERGY" } },
  { "Israel",        "R9 JERICHO",           "Strike",  { type = "land" }, "R9_JERICHO", nil, { "TEHRAN" } },
  { "Hezbollah",     "HEZBOLLAH BARRAGE",    "Strike",  { type = "land" }, "HZ_BARRAGE", nil, { "ISRAEL_NORTH" } },
  { "Iraqi Militias", "MILITIA STRIKE",       "Strike",  { type = "land" }, "IM_STRIKE",  nil, { "MILITIA_TGTS" } },
  { "Ansar Allah",   "HOUTHI RED SEA",       "Strike",  { type = "sea" },  "HOUTHI_RS",  nil, { "RED_SEA", "HOUTHI_ISRAEL" } },
  { "Ansar Allah",   "HOUTHI SAUDI STRIKE",  "Strike",  { type = "land" }, "HOUTHI_SA",  nil, { "HOUTHI_SAUDI" } },
  { "United States", "US OCA SOUTH", "Patrol", { type = "AAW", zone = box("US_OCA_SOUTH") }, "SUB:US OCA SOUTH" },
  { "United States", "US OCA NORTH", "Patrol", { type = "AAW", zone = box("US_OCA_NORTH") }, "SUB:US OCA NORTH" },
  { "United States", "US ASUW HORMUZ", "Patrol", { type = "SUR_SEA", zone = box("US_ASUW_HORMUZ") }, "SUB:US ASUW HORMUZ" },
  { "United States", "CSG STANDOFF JAMMING", "Support", { zone = box("US_ECM_HORMUZ") }, "SUB:CSG STANDOFF JAMMING" },
}

-- target side lookup from the spec (TARGET names are unique across sides)
local function unit_any(name)
  for _, s in ipairs({ "Iran", "United States", "GCC", "Israel", "Ansar Allah", "Hezbollah", "Iraqi Militias", "Qatar Uprising" }) do
    local u = g(function() return ScenEdit_GetUnit({ side = s, unitname = name }) end)
    if u then return u end
  end
  return nil
end

local function make(side, name, mtype, opts)
  local ex = g(function() return ScenEdit_GetMission(side, name) end)
  if ex ~= nil then return true, "kept" end
  local m = g(function() return ScenEdit_AddMission(side, name, mtype, opts) end)
  if m ~= nil then return true, "created" end
  local first = S(_errmsg_)
  -- naval strike sub-type is not confirmed on v1.09; fall back to 'land' (targets are units either way)
  if mtype == "Strike" and opts.type ~= "land" then
    m = g(function() return ScenEdit_AddMission(side, name, mtype, { type = "land" }) end)
    if m ~= nil then
      print("RAG_NOTE: Strike sub-type '" .. tostring(opts.type) .. "' rejected (" .. first .. "); 'land' accepted for " .. name)
      return true, "created(land)"
    end
  end
  -- a naval patrol: the sub-type names are not confirmed on this build (RAG 3 lists AAW, ASW
  -- and SEAD only). Try the documented spellings, then fall back to a strike on the IRGC Navy.
  if mtype == "Patrol" and opts.type ~= "AAW" and opts.type ~= "ASW" and opts.type ~= "SEAD" then
    for _, st in ipairs({ "SUR_SEA", "ASuW_Naval", "SEA", "SUR_MIXED" }) do
      m = g(function() return ScenEdit_AddMission(side, name, "Patrol", { type = st, zone = opts.zone }) end)
      if m ~= nil then pcall(ScenEdit_SetKeyValue, "eds_asuw_how", "patrol " .. st) return true, "created(patrol " .. st .. ")" end
    end
    m = g(function() return ScenEdit_AddMission(side, name, "Strike", { type = "land" }) end)
    if m ~= nil then
      pcall(ScenEdit_SetKeyValue, "eds_asuw_how", "strike")
      print("RAG_NOTE: no naval patrol sub-type accepted (" .. first .. "); " .. name .. " is a strike on the IRGC Navy and the swarm boats")
      return true, "created(strike)"
    end
  end
  -- support without a zone as a last resort
  if mtype == "Support" then
    m = g(function() return ScenEdit_AddMission(side, name, mtype, {}) end)
    if m ~= nil then return true, "created(no zone)" end
  end
  E("AddMission:" .. name)
  return false, first
end

local made, bad = 0, 0
for _, d in ipairs(M) do
  local side, name, mtype, opts, grp, filt, tgs = d[1], d[2], d[3], d[4], d[5], d[6], d[7]
  local ok, how = make(side, name, mtype, opts)
  if ok then made = made + 1 else bad = bad + 1 end
  if ok then
    pcall(ScenEdit_SetMission, side, name, { isactive = false })
    if not pcall(ScenEdit_SetDoctrine, { side = side, mission = name }, HOLD) then E("Doctrine:" .. name) end
    -- the Surovikin's Return settings: no air refuelling (aircraft queued on
    -- tankers ran out of fuel), partial flights allowed (pairs from one deck
    -- could not form a flight in the 14 Oct playtest), patrols stay in their box
    pcall(ScenEdit_SetDoctrine, { side = side, mission = name }, { use_refuel_unrep = 1 })
    local fs = 0
    -- support missions fly single aircraft (the G550 and the jammers would never form a pair)
    local fsz = (mtype == "Support") and 1 or 2
    for _, t in ipairs({ { flightSize = fsz }, { flightSizeCheck = false }, { oneThirdRule = false },
                         { strikeFlightSize = 2 }, { strikeUseFlightSize = false }, { strikeMinAircraftReq = 1 } }) do
      if pcall(ScenEdit_SetMission, side, name, t) then fs = fs + 1 end
    end
    -- strike groups go home with fuel in hand (Joker 20 % over Bingo, the flight together).
    -- Field names from the CMO doctrine docs; not in the knowledge pack: read back below.
    if mtype == "Strike" then
      pcall(ScenEdit_SetDoctrine, { side = side, mission = name }, { fuel_state_planned = "Joker20", fuel_state_rtb = "YesLastUnit" })
    end
    if mtype == "Patrol" then
      for _, t in ipairs({ { checkOPA = false }, { CheckOPA = false }, { checkWWR = false }, { CheckWWR = false }, { prosecutionZone = opts.zone } }) do
        pcall(ScenEdit_SetMission, side, name, t)
      end
    end
    local n = 0
    for _, un in ipairs(GROUP[grp] or {}) do
      if filt == nil or string.find(un, filt, 1, true) then
        local u = g(function() return ScenEdit_GetUnit({ side = side, unitname = un }) end)
        if u and pcall(ScenEdit_AssignUnitToMission, u.guid, name) then n = n + 1 end
      end
    end
    local tn = 0
    for _, tg in ipairs(tgs or {}) do
      local gl = {}
      for _, tname in ipairs(TARGET[tg] or {}) do
        if REACH[name] == nil or REACH[name][tname] then
          local tu = unit_any(tname)
          if tu then gl[#gl + 1] = tu.guid end
        end
      end
      if #gl > 0 then
        if pcall(ScenEdit_AssignUnitAsTarget, gl, name) then tn = tn + #gl else E("Targets:" .. name .. ":" .. tg) end
      end
    end
    if name == "US ASUW HORMUZ" and how == "created" then pcall(ScenEdit_SetKeyValue, "eds_asuw_how", "patrol " .. tostring(opts.type)) end
    if name == "US ASUW HORMUZ" and how == "created(strike)" then
      for _, tg in ipairs({ "IRAN_NAVY", "IRGCN_BOATS" }) do
        for _, tname in ipairs(TARGET[tg] or {}) do
          local tu = unit_any(tname)
          if tu then if pcall(ScenEdit_AssignUnitAsTarget, { tu.guid }, name) then tn = tn + 1 end end
        end
      end
    end
    local m = g(function() return ScenEdit_GetMission(side, name) end)
    local rd = g(function() return ScenEdit_GetDoctrine({ side = side, mission = name }) end)
    print(string.format("  %-14s %-22s %-15s assigned %2d/%2d  active=%-5s units=%-3d targets=%-3d flight options %d/6  refuel=%s",
      side, name, how, n, tn, S(m and m.isactive), C(m and g(function() return m.unitlist end)),
      C(m and g(function() return m.targetlist end)), fs, S(rd and rd.use_refuel_unrep)))
    if mtype == "Strike" and n > 0 and rd ~= nil and (rd.fuel_state_planned ~= nil or rd.fuel_state_rtb ~= nil) then
      print("    fuel doctrine " .. S(rd.fuel_state_planned) .. " / " .. S(rd.fuel_state_rtb))
    end
  end
end
print(string.format("missions ok=%d failed=%d", made, bad))
print("RAG_NOTE: EDS missions built inactive with mission doctrine HOLD; ladder events release them")
print("RAG_NOTE: EDS strike groups are split by base and given only targets in reach (REACH); naval patrol: " .. S(g(function() return ScenEdit_GetKeyValue("eds_asuw_how") end)))
print("=== 03 DONE. Next: 04 ===")
