-- ============================================================
-- ELECTION DAY SURPRISE  --  02 order of battle
-- 519 units, every DBID verified type-namespaced against DB3000 v515
-- (see EDS_DBID_AUDIT.md). Aircraft carry validated loadouts so the
-- AI-flown packages launch. Two passes: bases, ships and facilities
-- first, then hosted aircraft.
--
-- Placement guard: CMO rejects facilities in water and ships on land.
-- A rejected unit is retried on rings of offsets up to ~8 km and the
-- move is printed, so a coastline error fixes itself and stays visible.
--
-- Basing: the F-16CM SEAD squadron flies from Al Udeid and the GBU-28 F-15Es from
-- Prince Sultan (from farther bases their targets were out of reach without
-- tankers); the George H.W. Bush and Theodore Roosevelt groups sit close to the
-- launch box in the Gulf of Oman; the MEU F-35Bs carry GBU-49 (GPS/laser, moving targets and boats).
--
-- Conditions "as they are today" (alby001's brief):
--   * US Patriot/THAAD magazines emptied (only ready rounds remain) and
--     crews set to Novice: few interceptors of questionable efficiency.
--   * Israeli Arrow 3 and David's Sling magazines emptied the same way.
--   * Bases already battered: Al Udeid, Ali Al Salem, NSA Bahrain damaged.
--   * GCC fighters crated: Maintenance loadout, they cannot fly.
--   * Fixed sites are known to everyone (autodetectable); mobile launchers
--     and warships are not.
-- ============================================================
local g = function(f) local o, r = pcall(f) if o then return r end return nil end
local S = function(v) if v == nil then return "-" end return tostring(v) end
local E = function(tag)
  print("CMO_ERROR|FUNCTION=" .. S(_errfnc_) .. "|NUMBER=" .. S(_errnum_)
     .. "|MESSAGE=" .. S(_errmsg_) .. "|AT=" .. tag)
end
print("=== EDS 02 ORDER OF BATTLE ===")

local OOB = {
  { side="United States", type="Facility", name="Al Udeid AB", dbid=2413, lat=25.1170, lon=51.3150, db="Single-Unit Airfield (3x 4000m+ Runways)" },
  { side="United States", type="Facility", name="Al Dhafra AB", dbid=1996, lat=24.2480, lon=54.5470, db="Single-Unit Airfield (2x 4000m+ Runways)" },
  { side="United States", type="Facility", name="Prince Sultan AB", dbid=1996, lat=24.0620, lon=47.5800, db="Single-Unit Airfield (2x 4000m+ Runways)" },
  { side="United States", type="Facility", name="Ali Al Salem AB", dbid=430, lat=29.3470, lon=47.5210, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="United States", type="Facility", name="Ahmed Al Jaber AB", dbid=430, lat=28.9350, lon=47.7920, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="United States", type="Facility", name="Muwaffaq Salti AB", dbid=430, lat=31.8330, lon=36.7820, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="United States", type="Facility", name="Diego Garcia", dbid=1592, lat=-7.3130, lon=72.4110, db="Single-Unit Airfield (1x 3201-4000m Runway)" },
  { side="United States", type="Facility", name="CENTCOM Forward HQ", dbid=4142, lat=25.1230, lon=51.3300, db="HQ" },
  { side="United States", type="Facility", name="NSA Bahrain 5th Fleet HQ", dbid=2289, lat=26.2100, lon=50.6050, db="Building (Large Government Building)" },
  { side="United States", type="Facility", name="NSA Bahrain Port", dbid=2980, lat=26.2050, lon=50.6200, db="Single-Unit Port" },
  { side="United States", type="Facility", name="Camp Arifjan HQ", dbid=4142, lat=28.8750, lon=48.1620, db="HQ" },
  { side="United States", type="Facility", name="Camp Buehring", dbid=428, lat=29.6950, lon=47.4050, db="Building (Barracks)" },
  { side="United States", type="Facility", name="82nd Abn Plt Al Udeid #1", dbid=2962, lat=25.1300, lon=51.3000, db="Inf Plt (Ranger Platoon)" },
  { side="United States", type="Facility", name="82nd Abn Plt Al Udeid #2", dbid=2962, lat=25.1100, lon=51.3350, db="Inf Plt (Ranger Platoon)" },
  { side="United States", type="Facility", name="82nd Abn Plt Kuwait #1", dbid=2962, lat=28.8800, lon=48.1500, db="Inf Plt (Ranger Platoon)" },
  { side="United States", type="Facility", name="82nd Abn Plt Kuwait #2", dbid=2962, lat=29.7000, lon=47.4150, db="Inf Plt (Ranger Platoon)" },
  { side="United States", type="Facility", name="Patriot Al Udeid", dbid=294, lat=25.1050, lon=51.3000, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="United States", type="Facility", name="Patriot Al Dhafra", dbid=294, lat=24.2400, lon=54.5600, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="United States", type="Facility", name="Patriot Prince Sultan", dbid=294, lat=24.0500, lon=47.5900, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="United States", type="Facility", name="Patriot Ali Al Salem", dbid=294, lat=29.3400, lon=47.5300, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="United States", type="Facility", name="Patriot Camp Arifjan", dbid=294, lat=28.8700, lon=48.1700, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="United States", type="Facility", name="Patriot Muwaffaq Salti", dbid=294, lat=31.8250, lon=36.7950, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="United States", type="Facility", name="Patriot NSA Bahrain", dbid=294, lat=26.1950, lon=50.5900, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="United States", type="Facility", name="THAAD Prince Sultan", dbid=2346, lat=24.0800, lon=47.5600, db="SAM Bty (THAAD)" },
  { side="United States", type="Facility", name="THAAD Nevatim (US Army)", dbid=2346, lat=31.1900, lon=35.0300, db="SAM Bty (THAAD)" },
  { side="United States", type="Facility", name="RADR Team Al Udeid", dbid=3730, lat=25.1200, lon=51.3050, db="Command Post" },
  { side="United States", type="Facility", name="RADR Team Al Dhafra", dbid=3730, lat=24.2520, lon=54.5400, db="Command Post" },
  { side="United States", type="Facility", name="RADR Team Prince Sultan", dbid=3730, lat=24.0650, lon=47.5750, db="Command Post" },
  { side="United States", type="Facility", name="RADR Team Ali Al Salem", dbid=3730, lat=29.3500, lon=47.5150, db="Command Post" },
  { side="United States", type="Facility", name="RADR Team Muwaffaq Salti", dbid=3730, lat=31.8370, lon=36.7780, db="Command Post" },
  { side="United States", type="Aircraft", name="Al Udeid KC-135R", dbid=7712, base="Al Udeid AB", loadoutid=19801, n=6, db="KC-135R Stratotanker" },
  { side="United States", type="Aircraft", name="Al Udeid E-3G", dbid=3853, base="Al Udeid AB", loadoutid=8076, n=2, db="E-3G Sentry" },
  { side="United States", type="Aircraft", name="Al Udeid MQ-9A", dbid=5595, base="Al Udeid AB", loadoutid=6214, n=2, db="MQ-9A Reaper UAV" },
  { side="United States", type="Aircraft", name="Al Dhafra F-22A", dbid=5952, base="Al Dhafra AB", loadoutid=4521, n=8, db="F-22A Raptor" },
  { side="United States", type="Aircraft", name="Al Dhafra F-35A CAP", dbid=4876, base="Al Dhafra AB", loadoutid=1836, n=6, db="F-35A Lightning II" },
  { side="United States", type="Aircraft", name="Al Dhafra F-35A STRIKE", dbid=4876, base="Al Dhafra AB", loadoutid=1843, n=6, db="F-35A Lightning II" },
  { side="United States", type="Aircraft", name="Al Dhafra KC-46A", dbid=6620, base="Al Dhafra AB", loadoutid=18313, n=4, db="KC-46A Pegasus" },
  { side="United States", type="Aircraft", name="Al Dhafra MQ-9A", dbid=5595, base="Al Dhafra AB", loadoutid=6214, n=4, db="MQ-9A Reaper UAV" },
  { side="United States", type="Aircraft", name="Prince Sultan F-16CM CAP", dbid=4920, base="Prince Sultan AB", loadoutid=11218, n=6, db="F-16CM Blk 52 Falcon" },
  { side="United States", type="Aircraft", name="Al Udeid F-16CM SEAD", dbid=4920, base="Al Udeid AB", loadoutid=12076, n=6, db="F-16CM Blk 52 Falcon" },
  { side="United States", type="Aircraft", name="Prince Sultan KC-135R", dbid=7712, base="Prince Sultan AB", loadoutid=19801, n=4, db="KC-135R Stratotanker" },
  { side="United States", type="Aircraft", name="Ahmed Al Jaber F-16CM CAP", dbid=4920, base="Ahmed Al Jaber AB", loadoutid=11218, n=6, db="F-16CM Blk 52 Falcon" },
  { side="United States", type="Aircraft", name="Muwaffaq Salti F-15E JASSM", dbid=5456, base="Muwaffaq Salti AB", loadoutid=29049, n=8, db="F-15E Strike Eagle" },
  { side="United States", type="Aircraft", name="Prince Sultan F-15E GBU-28", dbid=5456, base="Prince Sultan AB", loadoutid=6118, n=4, db="F-15E Strike Eagle" },
  { side="United States", type="Aircraft", name="Muwaffaq Salti F-15E NUC", dbid=5456, base="Muwaffaq Salti AB", loadoutid=32367, n=2, db="F-15E Strike Eagle" },
  { side="United States", type="Aircraft", name="Diego Garcia B-2A MOP", dbid=7744, base="Diego Garcia", loadoutid=17272, n=4, db="B-2A Spirit" },
  { side="United States", type="Aircraft", name="Diego Garcia B-2A JASSM", dbid=7744, base="Diego Garcia", loadoutid=29971, n=2, db="B-2A Spirit" },
  { side="United States", type="Aircraft", name="Diego Garcia KC-135R", dbid=7712, base="Diego Garcia", loadoutid=19801, n=4, db="KC-135R Stratotanker" },
  { side="United States", type="Ship", name="CVN-73 George Washington", dbid=5167, lat=24.3000, lon=59.6000, db="CVN 73 George Washington [Nimitz Class]" },
  { side="United States", type="Ship", name="CG-62 Robert Smalls", dbid=5158, lat=24.4200, lon=59.5000, db="CG 62 Robert Smalls [Ticonderoga Baseline 3]" },
  { side="United States", type="Ship", name="DDG-119 Delbert D. Black", dbid=5139, lat=24.2000, lon=59.7200, db="DDG 119 Delbert D. Black [Arleigh Burke Flight IIA Technology Insertion]" },
  { side="United States", type="Ship", name="DDG-116 Thomas Hudner", dbid=5140, lat=24.3800, lon=59.7500, db="DDG 116 Thomas Hudner [Arleigh Burke Flight IIA Technology Insertion]" },
  { side="United States", type="Aircraft", name="CVW-5 F/A-18E CAP", dbid=5258, base="CVN-73 George Washington", loadoutid=28899, n=4, db="F/A-18E Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-5 F/A-18E SEAD", dbid=5258, base="CVN-73 George Washington", loadoutid=28900, n=2, db="F/A-18E Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-5 F/A-18E ASuW", dbid=5258, base="CVN-73 George Washington", loadoutid=28921, n=2, db="F/A-18E Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-5 F/A-18F JSOW", dbid=5257, base="CVN-73 George Washington", loadoutid=28863, n=4, db="F/A-18F Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-5 VFA-147 F-35C CAP", dbid=4872, base="CVN-73 George Washington", loadoutid=10098, n=2, db="F-35C Lightning II" },
  { side="United States", type="Aircraft", name="CVW-5 VFA-147 F-35C STRIKE", dbid=4872, base="CVN-73 George Washington", loadoutid=6945, n=2, db="F-35C Lightning II" },
  { side="United States", type="Aircraft", name="CVW-5 EA-18G AARGM", dbid=4518, base="CVN-73 George Washington", loadoutid=22927, n=2, db="EA-18G Growler" },
  { side="United States", type="Aircraft", name="CVW-5 EA-18G ECM", dbid=4518, base="CVN-73 George Washington", loadoutid=22929, db="EA-18G Growler" },
  { side="United States", type="Aircraft", name="CVW-5 E-2D", dbid=4293, base="CVN-73 George Washington", loadoutid=14629, n=2, db="E-2D Advanced Hawkeye" },
  { side="United States", type="Aircraft", name="CVW-5 MH-60R", dbid=5338, base="CVN-73 George Washington", loadoutid=1101, n=2, db="MH-60R Seahawk" },
  { side="United States", type="Ship", name="CVN-77 George H.W. Bush", dbid=3558, lat=23.4000, lon=59.6000, db="CVN 77 George Bush [Nimitz Class]" },
  { side="United States", type="Ship", name="DDG-113 John Finn", dbid=5141, lat=23.5200, lon=59.5000, db="DDG 113 John Finn [Arleigh Burke Flight IIA Restart]" },
  { side="United States", type="Ship", name="DDG-87 Mason", dbid=5137, lat=23.3000, lon=59.7200, db="DDG 87 Mason [Arleigh Burke Flight IIA]" },
  { side="United States", type="Ship", name="DDG-88 Preble", dbid=5138, lat=23.4800, lon=59.7500, db="DDG 88 Preble [Arleigh Burke Flight IIA]" },
  { side="United States", type="Aircraft", name="CVW-7 F/A-18E CAP", dbid=5258, base="CVN-77 George H.W. Bush", loadoutid=28899, n=6, db="F/A-18E Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-7 F/A-18E SEAD", dbid=5258, base="CVN-77 George H.W. Bush", loadoutid=28900, n=2, db="F/A-18E Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-7 F/A-18E ASuW", dbid=5258, base="CVN-77 George H.W. Bush", loadoutid=28921, n=2, db="F/A-18E Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-7 F/A-18F JSOW", dbid=5257, base="CVN-77 George H.W. Bush", loadoutid=28863, n=4, db="F/A-18F Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-7 EA-18G AARGM", dbid=4518, base="CVN-77 George H.W. Bush", loadoutid=22927, n=2, db="EA-18G Growler" },
  { side="United States", type="Aircraft", name="CVW-7 EA-18G ECM", dbid=4518, base="CVN-77 George H.W. Bush", loadoutid=22929, db="EA-18G Growler" },
  { side="United States", type="Aircraft", name="CVW-7 E-2D", dbid=4293, base="CVN-77 George H.W. Bush", loadoutid=14629, n=2, db="E-2D Advanced Hawkeye" },
  { side="United States", type="Aircraft", name="CVW-7 MH-60R", dbid=5338, base="CVN-77 George H.W. Bush", loadoutid=1101, n=2, db="MH-60R Seahawk" },
  { side="United States", type="Ship", name="CVN-71 Theodore Roosevelt", dbid=3552, lat=24.0000, lon=60.4000, db="CVN 71 Theodore Roosevelt [Nimitz Class]" },
  { side="United States", type="Ship", name="DDG-125 Jack H. Lucas", dbid=2718, lat=24.1200, lon=60.3000, db="DDG 125 Jack H. Lucas [Arleigh Burke Flight III]" },
  { side="United States", type="Ship", name="DDG-85 McCampbell", dbid=5135, lat=23.9000, lon=60.5200, db="DDG 85 McCampbell [Arleigh Burke Flight IIA]" },
  { side="United States", type="Ship", name="DDG-91 Pinckney", dbid=5168, lat=24.0800, lon=60.5500, db="DDG 91 Pinckney [Arleigh Burke Flight IIA]" },
  { side="United States", type="Aircraft", name="CVW-9 F/A-18E CAP", dbid=5258, base="CVN-71 Theodore Roosevelt", loadoutid=28899, n=4, db="F/A-18E Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-9 F/A-18E SEAD", dbid=5258, base="CVN-71 Theodore Roosevelt", loadoutid=28900, n=2, db="F/A-18E Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-9 F/A-18E ASuW", dbid=5258, base="CVN-71 Theodore Roosevelt", loadoutid=28921, n=2, db="F/A-18E Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-9 F/A-18F JSOW", dbid=5257, base="CVN-71 Theodore Roosevelt", loadoutid=28863, n=4, db="F/A-18F Super Hornet Blk II" },
  { side="United States", type="Aircraft", name="CVW-9 VFA-97 F-35C CAP", dbid=4872, base="CVN-71 Theodore Roosevelt", loadoutid=10098, n=2, db="F-35C Lightning II" },
  { side="United States", type="Aircraft", name="CVW-9 VFA-97 F-35C STRIKE", dbid=4872, base="CVN-71 Theodore Roosevelt", loadoutid=6945, n=2, db="F-35C Lightning II" },
  { side="United States", type="Aircraft", name="CVW-9 EA-18G AARGM", dbid=4518, base="CVN-71 Theodore Roosevelt", loadoutid=22927, n=2, db="EA-18G Growler" },
  { side="United States", type="Aircraft", name="CVW-9 EA-18G ECM", dbid=4518, base="CVN-71 Theodore Roosevelt", loadoutid=22929, db="EA-18G Growler" },
  { side="United States", type="Aircraft", name="CVW-9 E-2D", dbid=4293, base="CVN-71 Theodore Roosevelt", loadoutid=14629, n=2, db="E-2D Advanced Hawkeye" },
  { side="United States", type="Aircraft", name="CVW-9 MH-60R", dbid=5338, base="CVN-71 Theodore Roosevelt", loadoutid=1101, n=2, db="MH-60R Seahawk" },
  { side="United States", type="Ship", name="LHA-7 Tripoli", dbid=3563, lat=25.3000, lon=57.2000, db="LHA 6 America [Flight 0]" },
  { side="United States", type="Ship", name="LPD-28 Fort Lauderdale", dbid=5042, lat=25.2000, lon=57.3000, db="LPD 28 Fort Lauderdale [San Antonio Flight I]" },
  { side="United States", type="Ship", name="DDG-79 Oscar Austin", dbid=5131, lat=25.4000, lon=57.1000, db="DDG 79 Oscar Austin [Arleigh Burke Flight IIA]" },
  { side="United States", type="Aircraft", name="31st MEU F-35B CAP", dbid=3496, base="LHA-7 Tripoli", loadoutid=10064, n=4, db="F-35B Lightning II" },
  { side="United States", type="Aircraft", name="31st MEU F-35B STRIKE", dbid=3496, base="LHA-7 Tripoli", loadoutid=30272, n=4, db="F-35B Lightning II" },
  { side="United States", type="Aircraft", name="31st MEU MV-22B", dbid=5318, base="LHA-7 Tripoli", loadoutid=809, n=4, db="MV-22B Osprey" },
  { side="United States", type="Aircraft", name="31st MEU AH-1Z", dbid=4792, base="LHA-7 Tripoli", loadoutid=13752, n=2, db="AH-1Z Viper" },
  { side="United States", type="Ship", name="LHD-4 Boxer", dbid=3560, lat=26.4000, lon=52.8000, db="LHD 1 Wasp" },
  { side="United States", type="Ship", name="LPD-29 Richard M. McCool Jr.", dbid=4300, lat=26.3000, lon=52.9000, db="LPD 29 Richard M. McCool Jr. [San Antonio Flight I]" },
  { side="United States", type="Ship", name="DDG-103 Truxtun", dbid=5166, lat=26.5000, lon=52.7000, db="DDG 103 Truxtun [Arleigh Burke Flight IIA]" },
  { side="United States", type="Aircraft", name="11th MEU F-35B CAP", dbid=3496, base="LHD-4 Boxer", loadoutid=10064, n=2, db="F-35B Lightning II" },
  { side="United States", type="Aircraft", name="11th MEU F-35B STRIKE", dbid=3496, base="LHD-4 Boxer", loadoutid=30272, n=4, db="F-35B Lightning II" },
  { side="United States", type="Aircraft", name="11th MEU MV-22B", dbid=5318, base="LHD-4 Boxer", loadoutid=809, n=4, db="MV-22B Osprey" },
  { side="United States", type="Aircraft", name="11th MEU AH-1Z", dbid=4792, base="LHD-4 Boxer", loadoutid=13752, n=2, db="AH-1Z Viper" },
  { side="United States", type="Ship", name="LHD-8 Makin Island", dbid=3562, lat=24.8000, lon=58.4000, db="LHD 8 Makin Island [Wasp Class]" },
  { side="United States", type="Ship", name="DDG-81 Winston S. Churchill", dbid=5169, lat=24.9000, lon=58.3000, db="DDG 81 Winston S. Churchill [Arleigh Burke Flight IIA]" },
  { side="United States", type="Aircraft", name="13th MEU F-35B CAP", dbid=3496, base="LHD-8 Makin Island", loadoutid=10064, n=2, db="F-35B Lightning II" },
  { side="United States", type="Aircraft", name="13th MEU F-35B STRIKE", dbid=3496, base="LHD-8 Makin Island", loadoutid=30272, n=4, db="F-35B Lightning II" },
  { side="United States", type="Aircraft", name="13th MEU MV-22B", dbid=5318, base="LHD-8 Makin Island", loadoutid=809, n=4, db="MV-22B Osprey" },
  { side="United States", type="Aircraft", name="13th MEU AH-1Z", dbid=4792, base="LHD-8 Makin Island", loadoutid=13752, n=2, db="AH-1Z Viper" },
  { side="United States", type="Aircraft", name="31st MEU CH-53E", dbid=7608, base="LHA-7 Tripoli", loadoutid=2785, n=2, db="CH-53E Super Stallion" },
  { side="United States", type="Ship", name="DDG-72 Mahan", dbid=5163, lat=21.0000, lon=38.4000, db="DDG 72 Mahan [Arleigh Burke Flight II]" },
  { side="United States", type="Ship", name="DDG-51 Arleigh Burke", dbid=5128, lat=17.5000, lon=40.3000, db="DDG 51 Arleigh Burke [Flight I]" },
  { side="United States", type="Submarine", name="SSN-784 North Dakota", dbid=828, lat=24.9000, lon=58.9000, depth=80, db="SSN 784 North Dakota [Virginia Blk III/IV]" },
  { side="United States", type="Submarine", name="SSN-774 Virginia", dbid=830, lat=23.2000, lon=61.6000, depth=80, db="SSN 774 Virginia [Blk I/II]" },
  { side="United States", type="Ship", name="T-AO 205 John Lewis", dbid=3521, lat=24.1000, lon=59.8500, db="T-AO 205 John Lewis" },
  { side="Iran", type="Facility", name="Isfahan 8th TFB", dbid=1996, lat=32.6210, lon=51.6970, db="Single-Unit Airfield (2x 4000m+ Runways)" },
  { side="Iran", type="Facility", name="Hamadan 3rd TFB", dbid=1996, lat=35.2120, lon=48.6540, db="Single-Unit Airfield (2x 4000m+ Runways)" },
  { side="Iran", type="Facility", name="Tabriz 2nd TFB", dbid=430, lat=38.1340, lon=46.2350, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Iran", type="Facility", name="Bushehr 6th TFB", dbid=430, lat=28.9450, lon=50.8350, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Iran", type="Facility", name="Bandar Abbas 9th TFB", dbid=430, lat=27.2180, lon=56.3780, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Iran", type="Facility", name="Shiraz 7th TFB", dbid=430, lat=29.5400, lon=52.5900, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Iran", type="Facility", name="Dezful 4th TFB", dbid=430, lat=32.4340, lon=48.3980, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Iran", type="Aircraft", name="Isfahan F-14AM", dbid=1312, base="Isfahan 8th TFB", loadoutid=16981, n=8, db="F-14A Tomcat [F-14AM]" },
  { side="Iran", type="Aircraft", name="Tabriz MiG-29A", dbid=1346, base="Tabriz 2nd TFB", loadoutid=5281, n=6, db="MiG-29 Fulcrum A" },
  { side="Iran", type="Aircraft", name="Bandar Abbas Su-24MK", dbid=6740, base="Bandar Abbas 9th TFB", loadoutid=1047, n=6, db="Su-24MK Fencer D" },
  { side="Iran", type="Aircraft", name="Bushehr F-4E", dbid=3896, base="Bushehr 6th TFB", loadoutid=414, n=6, db="F-4E Phantom II" },
  { side="Iran", type="Aircraft", name="Bandar Abbas Mohajer-6", dbid=5022, base="Bandar Abbas 9th TFB", loadoutid=28102, n=4, db="Mohajer-6 UAV" },
  { side="Iran", type="Facility", name="Pickaxe Mountain Portal North", dbid=4703, lat=33.7050, lon=51.7400, db="Underground Hardened Bunker" },
  { side="Iran", type="Facility", name="Pickaxe Mountain Portal South", dbid=4703, lat=33.6950, lon=51.7330, db="Underground Hardened Bunker" },
  { side="Iran", type="Facility", name="Natanz FEP", dbid=2926, lat=33.7247, lon=51.7266, db="Underground Hardened Bunker" },
  { side="Iran", type="Facility", name="Fordow FFEP", dbid=2926, lat=34.8847, lon=50.9956, db="Underground Hardened Bunker" },
  { side="Iran", type="Facility", name="Isfahan UCF", dbid=115, lat=32.5920, lon=51.8280, db="Building (Large)" },
  { side="Iran", type="Facility", name="Bushehr NPP", dbid=48, lat=28.8300, lon=50.8860, db="Building (Reactor)" },
  { side="Iran", type="Facility", name="IRGC HQ Tehran", dbid=4142, lat=35.7300, lon=51.4500, db="HQ" },
  { side="Iran", type="Facility", name="Khatam al-Anbiya Central HQ", dbid=5, lat=35.7900, lon=51.4200, db="Bunker (Large C3M)" },
  { side="Iran", type="Facility", name="IRGC Aerospace Force HQ", dbid=100, lat=35.7100, lon=51.3300, db="Bunker (Medium C3M)" },
  { side="Iran", type="Facility", name="Tehran Government District", dbid=2289, lat=35.7000, lon=51.4200, db="Building (Large Government Building)" },
  { side="Iran", type="Facility", name="Tehran Center", dbid=115, lat=35.6890, lon=51.3890, db="Building (Large)" },
  { side="Iran", type="Facility", name="Kheibar Shekan Bn Kermanshah", dbid=3770, lat=34.3300, lon=47.1500, db="SSM Bn (Kheibar Shekan TEL x 2)" },
  { side="Iran", type="Facility", name="Kheibar Shekan Bn Tabriz", dbid=3770, lat=38.0500, lon=46.4000, db="SSM Bn (Kheibar Shekan TEL x 2)" },
  { side="Iran", type="Facility", name="Kheibar Shekan Bn Khorramabad", dbid=3770, lat=33.5000, lon=48.3000, db="SSM Bn (Kheibar Shekan TEL x 2)" },
  { side="Iran", type="Facility", name="Kheibar Shekan Bn Isfahan", dbid=3770, lat=32.7000, lon=51.5000, db="SSM Bn (Kheibar Shekan TEL x 2)" },
  { side="Iran", type="Facility", name="Emad-3 Bn Khorramabad", dbid=3771, lat=33.5300, lon=48.2400, db="SSM Bn (Emad-3 [Ghadr-1/Shahab-3 Mod] TEL x 6)" },
  { side="Iran", type="Facility", name="Emad-3 Bn Shiraz", dbid=3771, lat=29.4800, lon=52.7500, db="SSM Bn (Emad-3 [Ghadr-1/Shahab-3 Mod] TEL x 6)" },
  { side="Iran", type="Facility", name="Haj Qasem Bn Kermanshah", dbid=3768, lat=34.2500, lon=47.3000, db="SSM Bn (Qasem [Zolfaghar Mod] TEL x 2)" },
  { side="Iran", type="Facility", name="Haj Qasem Bn Hamadan", dbid=3768, lat=34.8000, lon=48.5000, db="SSM Bn (Qasem [Zolfaghar Mod] TEL x 2)" },
  { side="Iran", type="Facility", name="Fattah-1 Bn Tabriz", dbid=4534, lat=38.0000, lon=46.2000, db="SSM Bn (Fattah-1 TEL x 6)" },
  { side="Iran", type="Facility", name="Fattah-1 Bn Isfahan", dbid=4534, lat=32.5500, lon=51.5500, db="SSM Bn (Fattah-1 TEL x 6)" },
  { side="Iran", type="Facility", name="Dezful Bn Dezful", dbid=3767, lat=32.4000, lon=48.4500, db="SSM Bn (Dezful [Zolfaghar Mod] TEL x 2)" },
  { side="Iran", type="Facility", name="Dezful Bn Ahvaz", dbid=3767, lat=31.3500, lon=48.8000, db="SSM Bn (Dezful [Zolfaghar Mod] TEL x 2)" },
  { side="Iran", type="Facility", name="Hoveyzeh Bn Ahvaz", dbid=3790, lat=31.2500, lon=48.6000, db="SSM Bn (Hoveyzeh [Soumar Mod] TEL x 4)" },
  { side="Iran", type="Facility", name="Hoveyzeh Bn Bushehr", dbid=3790, lat=29.0500, lon=51.0500, db="SSM Bn (Hoveyzeh [Soumar Mod] TEL x 4)" },
  { side="Iran", type="Facility", name="Shahed-136 Bty Bandar Abbas", dbid=3665, lat=27.2800, lon=56.3000, db="SSM Bty (Shahed-136)" },
  { side="Iran", type="Facility", name="Shahed-136 Bty Jask", dbid=3665, lat=25.7500, lon=57.9000, db="SSM Bty (Shahed-136)" },
  { side="Iran", type="Facility", name="Shahed-136 Bty Bushehr", dbid=3665, lat=29.0500, lon=51.0000, db="SSM Bty (Shahed-136)" },
  { side="Iran", type="Facility", name="Shahed-136 Bty Ahvaz", dbid=3665, lat=31.3500, lon=48.7500, db="SSM Bty (Shahed-136)" },
  { side="Iran", type="Facility", name="Shahed-136 Bty Shiraz", dbid=3665, lat=29.6000, lon=52.5000, db="SSM Bty (Shahed-136)" },
  { side="Iran", type="Facility", name="Shahed-136 Bty Kermanshah", dbid=3665, lat=34.2500, lon=47.0000, db="SSM Bty (Shahed-136)" },
  { side="Iran", type="Facility", name="Shahed-238 Bty Isfahan", dbid=4516, lat=32.5500, lon=51.6000, db="SSM Bty (Shahed-238)" },
  { side="Iran", type="Facility", name="Shahed-238 Bty Kerman", dbid=4516, lat=30.3000, lon=57.0000, db="SSM Bty (Shahed-238)" },
  { side="Iran", type="Facility", name="Zolfaghar Bn Bushehr", dbid=3766, lat=29.0000, lon=51.1500, db="SSM Bn (Zolfaghar [BM-700] TEL x 2)" },
  { side="Iran", type="Facility", name="Zolfaghar Bn Ahvaz", dbid=3766, lat=31.4000, lon=48.6500, db="SSM Bn (Zolfaghar [BM-700] TEL x 2)" },
  { side="Iran", type="Facility", name="Shahed-131 Bty Chabahar", dbid=3743, lat=25.4000, lon=60.6000, db="SSM Bty (Shahed-131)" },
  { side="Iran", type="Facility", name="Shahed-131 Bty Bushehr", dbid=3743, lat=29.1000, lon=50.9500, db="SSM Bty (Shahed-131)" },
  { side="Iran", type="Facility", name="Kermanshah Missile City", dbid=3289, lat=34.3600, lon=47.2500, db="SSM Barrage Silo (Emad [Ghadr-1/Shahab-3 Mod])" },
  { side="Iran", type="Facility", name="Khorramabad Missile City", dbid=3289, lat=33.4500, lon=48.3500, db="SSM Barrage Silo (Emad [Ghadr-1/Shahab-3 Mod])" },
  { side="Iran", type="Facility", name="Ghadr-F Bn Shiraz", dbid=3772, lat=29.6500, lon=52.4000, db="SSM Bn (Ghadr-F TEL x 6)" },
  { side="Iran", type="Facility", name="Ghadr-F Bn Kerman", dbid=3772, lat=30.2500, lon=57.1000, db="SSM Bn (Ghadr-F TEL x 6)" },
  { side="Iran", type="Facility", name="Paveh Bty Bandar Abbas", dbid=4262, lat=27.3500, lon=56.2000, db="SSM Bty (3x Paveh)" },
  { side="Iran", type="Facility", name="Paveh Bty Bushehr", dbid=4262, lat=28.9000, lon=51.2000, db="SSM Bty (3x Paveh)" },
  { side="Iran", type="Facility", name="Shahed-136 Bty Lar", dbid=3665, lat=27.6800, lon=54.3200, db="SSM Bty (Shahed-136)" },
  { side="Iran", type="Facility", name="Shahed-136 Bty Bandar Lengeh", dbid=3665, lat=26.6500, lon=54.9000, db="SSM Bty (Shahed-136)" },
  { side="Iran", type="Facility", name="Missile Storage Kermanshah", dbid=1731, lat=34.3800, lon=47.2000, db="Ammo Bunker (Mountain)" },
  { side="Iran", type="Facility", name="Missile Storage Khorramabad", dbid=1731, lat=33.4700, lon=48.3800, db="Ammo Bunker (Mountain)" },
  { side="Iran", type="Facility", name="Missile Storage Shiraz", dbid=1731, lat=29.5200, lon=52.8000, db="Ammo Bunker (Mountain)" },
  { side="Iran", type="Facility", name="Khalij Fars Bn Bandar Abbas", dbid=3778, lat=27.3000, lon=56.4500, db="SSM Bn (Khalij Fars [Fateh 110 Mod] ASBM TEL x 4)" },
  { side="Iran", type="Facility", name="Khalij Fars Bn Jask", dbid=3778, lat=25.7200, lon=57.8000, db="SSM Bn (Khalij Fars [Fateh 110 Mod] ASBM TEL x 4)" },
  { side="Iran", type="Facility", name="Khalij Fars Bn Chabahar", dbid=3778, lat=25.3800, lon=60.6500, db="SSM Bn (Khalij Fars [Fateh 110 Mod] ASBM TEL x 4)" },
  { side="Iran", type="Facility", name="Zolfaghar Basir Bn Minab", dbid=3789, lat=27.1500, lon=57.0500, db="SSM Bn (Zolfaghar Basir ASBM TEL x 2)" },
  { side="Iran", type="Facility", name="Zolfaghar Basir Bn Kerman", dbid=3789, lat=30.2000, lon=57.0500, db="SSM Bn (Zolfaghar Basir ASBM TEL x 2)" },
  { side="Iran", type="Facility", name="Hormuz-2 Bn Bandar Abbas", dbid=3788, lat=27.3200, lon=56.2500, db="SSM Bn (Hormuz-2 ASBM TEL x 2)" },
  { side="Iran", type="Facility", name="Abu Mahdi Bn Jask", dbid=3791, lat=25.8000, lon=57.9500, db="SSM Bn (Abu Mahdi [Hoveyzeh Mod] TEL x 4)" },
  { side="Iran", type="Facility", name="Abu Mahdi Bn Bushehr", dbid=3791, lat=28.9800, lon=50.9500, db="SSM Bn (Abu Mahdi [Hoveyzeh Mod] TEL x 4)" },
  { side="Iran", type="Facility", name="Ghader Bn Qeshm", dbid=2212, lat=26.7800, lon=55.8500, db="SSM Bn (Ghader)" },
  { side="Iran", type="Facility", name="Ghader Bn Sirik", dbid=2212, lat=26.5200, lon=57.1200, db="SSM Bn (Ghader)" },
  { side="Iran", type="Facility", name="Ghader Bn Bandar Lengeh", dbid=2212, lat=26.5800, lon=54.9300, db="SSM Bn (Ghader)" },
  { side="Iran", type="Facility", name="Khorramshahr-2 Bn Kermanshah", dbid=3774, lat=34.4500, lon=47.0500, db="SSM Bn (Khorramshahr-2 [Hwasong-10 Mod] TEL x 2)" },
  { side="Iran", type="Facility", name="Khorramshahr-2 Bn Semnan", dbid=3774, lat=35.2300, lon=53.9200, db="SSM Bn (Khorramshahr-2 [Hwasong-10 Mod] TEL x 2)" },
  { side="Iran", type="Facility", name="Fattah-2 Bn Kermanshah", dbid=4535, lat=34.2000, lon=46.9000, db="SSM Bn (Fattah-2 TEL x 6)" },
  { side="Iran", type="Facility", name="Fattah-2 Bn Tabriz", dbid=4535, lat=38.1000, lon=46.0500, db="SSM Bn (Fattah-2 TEL x 6)" },
  { side="Iran", type="Facility", name="Ghadr-F Bn Kermanshah", dbid=3772, lat=34.3000, lon=46.8000, db="SSM Bn (Ghadr-F TEL x 6)" },
  { side="Iran", type="Facility", name="Hoveyzeh Bn Kermanshah", dbid=3790, lat=34.4000, lon=46.9500, db="SSM Bn (Hoveyzeh [Soumar Mod] TEL x 4)" },
  { side="Iran", type="Facility", name="Bavar-373 Tehran", dbid=3229, lat=35.7500, lon=51.3000, db="SAM Bty (Bavar-373)" },
  { side="Iran", type="Facility", name="Bavar-373 Isfahan", dbid=3229, lat=32.6500, lon=51.7500, db="SAM Bty (Bavar-373)" },
  { side="Iran", type="Facility", name="Bavar-373 Bushehr", dbid=3229, lat=28.9000, lon=50.9000, db="SAM Bty (Bavar-373)" },
  { side="Iran", type="Facility", name="S-300PMU2 Natanz", dbid=3013, lat=33.7300, lon=51.7000, db="SAM Bn (SA-20b Gargoyle [S-300PMU-2 Favorit])" },
  { side="Iran", type="Facility", name="S-300PMU2 Fordow", dbid=3013, lat=34.8600, lon=50.9500, db="SAM Bn (SA-20b Gargoyle [S-300PMU-2 Favorit])" },
  { side="Iran", type="Facility", name="Khordad-15 Bandar Abbas", dbid=3783, lat=27.2500, lon=56.3500, db="SAM Bty (Khordad-15 [Talash Mod])" },
  { side="Iran", type="Facility", name="Khordad-15 Ahvaz", dbid=3783, lat=31.3000, lon=48.6500, db="SAM Bty (Khordad-15 [Talash Mod])" },
  { side="Iran", type="Facility", name="Khordad-15 Kermanshah", dbid=3783, lat=34.3000, lon=47.1000, db="SAM Bty (Khordad-15 [Talash Mod])" },
  { side="Iran", type="Facility", name="Khordad-3 Bn Tabriz", dbid=3324, lat=38.1000, lon=46.3000, db="SAM Bn (Khordad-3 [Raad Mod])" },
  { side="Iran", type="Facility", name="Khordad-3 Bn Shiraz", dbid=3324, lat=29.5600, lon=52.6000, db="SAM Bn (Khordad-3 [Raad Mod])" },
  { side="Iran", type="Facility", name="Tor-M1 Natanz", dbid=3785, lat=33.7100, lon=51.7300, db="SAM Plt (Dezful [Mod. 9K330 Tor-M1K Copy])" },
  { side="Iran", type="Facility", name="Tor-M1 Fordow", dbid=3785, lat=34.8800, lon=50.9800, db="SAM Plt (Dezful [Mod. 9K330 Tor-M1K Copy])" },
  { side="Iran", type="Facility", name="Tor-M1 Isfahan", dbid=3785, lat=32.5900, lon=51.8200, db="SAM Plt (Dezful [Mod. 9K330 Tor-M1K Copy])" },
  { side="Iran", type="Facility", name="Tor-M1 Bushehr NPP", dbid=3785, lat=28.8400, lon=50.8950, db="SAM Plt (Dezful [Mod. 9K330 Tor-M1K Copy])" },
  { side="Iran", type="Facility", name="Najm-802 Radar Bandar Abbas", dbid=3236, lat=27.2000, lon=56.3000, db="Radar (Najm-802 PESA)" },
  { side="Iran", type="Facility", name="Najm-802 Radar Bushehr", dbid=3236, lat=28.9700, lon=50.8600, db="Radar (Najm-802 PESA)" },
  { side="Iran", type="Facility", name="Ghadir OTH Radar Garmsar", dbid=2611, lat=35.2000, lon=52.2000, db="Radar (Ghadir OTH-B)" },
  { side="Iran", type="Facility", name="Rezonans Radar Tehran", dbid=3321, lat=35.8000, lon=51.5000, db="Radar (Rezonans-NE OTH)" },
  { side="Iran", type="Facility", name="Kharg Island Tanks North", dbid=76, lat=29.2500, lon=50.3150, db="Diesel (750k Liter Tank)" },
  { side="Iran", type="Facility", name="Kharg Island Tanks South", dbid=76, lat=29.2350, lon=50.3100, db="Diesel (750k Liter Tank)" },
  { side="Iran", type="Facility", name="Kharg Island Terminal", dbid=2980, lat=29.2300, lon=50.3250, db="Single-Unit Port" },
  { side="Iran", type="Facility", name="Abadan Refinery", dbid=149, lat=30.3450, lon=48.2820, db="Structure (Oil Refinery)" },
  { side="Iran", type="Facility", name="Bandar Abbas Refinery", dbid=149, lat=27.2000, lon=56.0800, db="Structure (Oil Refinery)" },
  { side="Iran", type="Facility", name="Isfahan Refinery", dbid=149, lat=32.7800, lon=51.5800, db="Structure (Oil Refinery)" },
  { side="Iran", type="Facility", name="South Pars Gas Complex", dbid=149, lat=27.5000, lon=52.5900, db="Structure (Oil Refinery)" },
  { side="Iran", type="Facility", name="Damavand Power Plant", dbid=598, lat=35.5300, lon=51.9000, db="Structure (Power Station - Gas)" },
  { side="Iran", type="Facility", name="Bandar Abbas Power Plant", dbid=598, lat=27.2200, lon=56.1500, db="Structure (Power Station - Gas)" },
  { side="Iran", type="Facility", name="Tehran Grid Node", dbid=164, lat=35.6600, lon=51.3000, db="Building (Electric Sub Station)" },
  { side="Iran", type="Facility", name="Bandar Abbas Naval Base", dbid=2980, lat=27.1450, lon=56.2000, db="Single-Unit Port" },
  { side="Iran", type="Facility", name="Bandar Abbas Sub Pens", dbid=109, lat=27.1560, lon=56.2060, db="Structure (Submarine Pens)" },
  { side="Iran", type="Ship", name="76 Jamaran", dbid=2550, lat=25.6000, lon=57.6000, db="76 Jamaran [Moudge Class]" },
  { side="Iran", type="Ship", name="78 Deylaman", dbid=4898, lat=26.4000, lon=55.6000, db="78 Deylaman [Moudge Class]" },
  { side="Iran", type="Ship", name="FS 313-01 Shahid Soleimani", dbid=4538, lat=26.7000, lon=55.2000, db="FS 313-01 Shahid Soleimani" },
  { side="Iran", type="Ship", name="C 110-4 Shahid Bagheri", dbid=4938, lat=26.2000, lon=56.1000, db="C 110-4 Shahid Bagheri" },
  { side="Iran", type="Ship", name="441 Makran", dbid=3769, lat=25.2000, lon=58.0000, db="441 Makran" },
  { side="Iran", type="Ship", name="IRGCN Peykaap III #1", dbid=2098, lat=26.7200, lon=55.9500, db="Peykaap III [Zolfaghar]" },
  { side="Iran", type="Ship", name="IRGCN Peykaap III #2", dbid=2098, lat=26.7500, lon=56.0500, db="Peykaap III [Zolfaghar]" },
  { side="Iran", type="Ship", name="IRGCN Peykaap III #3", dbid=2098, lat=26.7000, lon=56.1500, db="Peykaap III [Zolfaghar]" },
  { side="Iran", type="Ship", name="IRGCN Peykaap III #4", dbid=2098, lat=26.7800, lon=56.2500, db="Peykaap III [Zolfaghar]" },
  { side="Iran", type="Ship", name="IRGCN Peykaap III #5", dbid=2098, lat=26.6600, lon=56.3500, db="Peykaap III [Zolfaghar]" },
  { side="Iran", type="Ship", name="IRGCN Peykaap III #6", dbid=2098, lat=26.6000, lon=56.4200, db="Peykaap III [Zolfaghar]" },
  { side="Iran", type="Ship", name="IRGCN Peykaap III #7", dbid=2098, lat=26.5500, lon=56.3000, db="Peykaap III [Zolfaghar]" },
  { side="Iran", type="Ship", name="IRGCN Peykaap III #8", dbid=2098, lat=26.6200, lon=56.2000, db="Peykaap III [Zolfaghar]" },
  { side="Iran", type="Ship", name="IRGCN Heidar #1", dbid=4114, lat=26.4500, lon=56.0500, db="Heidar" },
  { side="Iran", type="Ship", name="IRGCN Heidar #2", dbid=4114, lat=26.4000, lon=56.1500, db="Heidar" },
  { side="Iran", type="Ship", name="IRGCN Heidar #3", dbid=4114, lat=26.3500, lon=56.2500, db="Heidar" },
  { side="Iran", type="Ship", name="IRGCN Heidar #4", dbid=4114, lat=26.5000, lon=56.3000, db="Heidar" },
  { side="Iran", type="Ship", name="IRGCN Heidar #5", dbid=4114, lat=26.3000, lon=56.3500, db="Heidar" },
  { side="Iran", type="Ship", name="IRGCN Heidar #6", dbid=4114, lat=26.4200, lon=56.4000, db="Heidar" },
  { side="Iran", type="Submarine", name="942 Ghadir #1", dbid=734, lat=26.3000, lon=56.7000, depth=40, db="942 Ghadir [IS-120]" },
  { side="Iran", type="Submarine", name="942 Ghadir #2", dbid=734, lat=25.9000, lon=57.1000, depth=40, db="942 Ghadir [IS-120]" },
  { side="Iran", type="Submarine", name="942 Ghadir #3", dbid=734, lat=25.2000, lon=58.3000, depth=40, db="942 Ghadir [IS-120]" },
  { side="Iran", type="Submarine", name="942 Ghadir #4", dbid=734, lat=26.5500, lon=55.4000, depth=40, db="942 Ghadir [IS-120]" },
  { side="Iran", type="Submarine", name="901 Taregh", dbid=313, lat=24.9000, lon=58.2000, depth=80, db="901 Taregh [PL-877EKM Kilo]" },
  { side="Israel", type="Facility", name="Nevatim AB", dbid=430, lat=31.2080, lon=35.0120, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Israel", type="Facility", name="Hatzerim AB", dbid=430, lat=31.2340, lon=34.6630, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Israel", type="Facility", name="Ramon AB", dbid=430, lat=30.7760, lon=34.6670, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Israel", type="Facility", name="Tel Nof AB", dbid=430, lat=31.8400, lon=34.8220, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Israel", type="Facility", name="Ramat David AB", dbid=430, lat=32.6650, lon=35.1800, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="Israel", type="Aircraft", name="Nevatim F-35I CAP", dbid=4700, base="Nevatim AB", loadoutid=17766, n=4, db="F-35I Lightning II [Adir]" },
  { side="Israel", type="Aircraft", name="Nevatim F-35I STRIKE", dbid=4700, base="Nevatim AB", loadoutid=30279, n=4, db="F-35I Lightning II [Adir]" },
  { side="Israel", type="Aircraft", name="Nevatim G550 Oron", dbid=5625, base="Nevatim AB", loadoutid=8633, db="Gulfstream G550 AEW [Oron]" },
  { side="Israel", type="Aircraft", name="Hatzerim F-15I SDB", dbid=4776, base="Hatzerim AB", loadoutid=12313, n=4, db="F-15I Eagle [Raam]" },
  { side="Israel", type="Aircraft", name="Hatzerim F-15I GBU-28", dbid=4776, base="Hatzerim AB", loadoutid=18157, n=4, db="F-15I Eagle [Raam]" },
  { side="Israel", type="Aircraft", name="Ramon F-16I CAP", dbid=4895, base="Ramon AB", loadoutid=18124, n=4, db="F-16I Falcon [Sufa]" },
  { side="Israel", type="Aircraft", name="Hatzerim F-15I ENERGY", dbid=4776, base="Hatzerim AB", loadoutid=22038, n=4, db="F-15I Eagle [Raam]" },
  { side="Israel", type="Aircraft", name="Ramat David F-16I CAP", dbid=4895, base="Ramat David AB", loadoutid=18124, n=4, db="F-16I Falcon [Sufa]" },
  { side="Israel", type="Facility", name="Arrow 3 Palmachim", dbid=2624, lat=31.9000, lon=34.7700, db="SAM Bty (Arrow 3)" },
  { side="Israel", type="Facility", name="Arrow 3 Negev", dbid=2624, lat=31.2000, lon=34.9500, db="SAM Bty (Arrow 3)" },
  { side="Israel", type="Facility", name="David's Sling Center", dbid=3175, lat=32.0500, lon=34.8800, db="SAM Bty (David's Sling)" },
  { side="Israel", type="Facility", name="David's Sling North", dbid=3175, lat=32.7000, lon=35.1000, db="SAM Bty (David's Sling)" },
  { side="Israel", type="Facility", name="Iron Dome Tel Aviv North", dbid=2607, lat=32.1000, lon=34.8500, db="SAM Bty (Iron Dome)" },
  { side="Israel", type="Facility", name="Iron Dome Tel Aviv South", dbid=2607, lat=32.0200, lon=34.8000, db="SAM Bty (Iron Dome)" },
  { side="Israel", type="Facility", name="Iron Dome Haifa", dbid=2607, lat=32.7800, lon=35.0200, db="SAM Bty (Iron Dome)" },
  { side="Israel", type="Facility", name="Iron Dome Beersheba", dbid=2607, lat=31.2500, lon=34.8000, db="SAM Bty (Iron Dome)" },
  { side="Israel", type="Facility", name="Iron Dome Galilee", dbid=2607, lat=32.9500, lon=35.4000, db="SAM Bty (Iron Dome)" },
  { side="Israel", type="Facility", name="Patriot Israel Center", dbid=1609, lat=31.9500, lon=34.9000, db="SAM Bty (Patriot [PAC-2 GEM+])" },
  { side="Israel", type="Facility", name="Jericho 3 Plt Sdot Micha A", dbid=1554, lat=31.7150, lon=34.9130, db="SSM Plt (Jericho 3 TEL)" },
  { side="Israel", type="Facility", name="Jericho 3 Plt Sdot Micha B", dbid=1555, lat=31.7250, lon=34.9050, db="SSM Plt (Jericho 3 TEL)" },
  { side="Israel", type="Facility", name="Kirya IDF HQ Tel Aviv", dbid=4142, lat=32.0730, lon=34.7890, db="HQ" },
  { side="Israel", type="Facility", name="Tel Aviv Center", dbid=115, lat=32.0800, lon=34.7900, db="Building (Large)" },
  { side="Israel", type="Facility", name="Reading Power Station", dbid=598, lat=32.1000, lon=34.7950, db="Structure (Power Station - Gas)" },
  { side="Israel", type="Facility", name="Orot Rabin Power Station", dbid=3896, lat=32.4700, lon=34.8900, db="Structure (Power Station - Coal)" },
  { side="Israel", type="Facility", name="Haifa Bazan Refinery", dbid=149, lat=32.8000, lon=35.0500, db="Structure (Oil Refinery)" },
  { side="Israel", type="Facility", name="Northern Command HQ Safed", dbid=4142, lat=32.9650, lon=35.4950, db="HQ" },
  { side="Israel", type="Facility", name="Eilat Port", dbid=2980, lat=29.5450, lon=34.9550, db="Single-Unit Port" },
  { side="Israel", type="Facility", name="Sorek Desalination", dbid=17, lat=31.9400, lon=34.7200, db="Building (Pump House)" },
  { side="Israel", type="Facility", name="Jerusalem Government Quarter", dbid=2289, lat=31.7770, lon=35.2050, db="Building (Large Government Building)" },
  { side="GCC", type="Facility", name="King Abdulaziz AB", dbid=430, lat=26.2650, lon=50.1520, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="GCC", type="Facility", name="Al Minhad AB", dbid=430, lat=25.0270, lon=55.3660, db="Single-Unit Airfield (2x 3201-4000m Runways)" },
  { side="GCC", type="Aircraft", name="RSAF F-15SA (crated)", dbid=2780, base="King Abdulaziz AB", loadoutid=4, n=6, db="F-15SA Eagle" },
  { side="GCC", type="Aircraft", name="RSAF Typhoon (crated)", dbid=3892, base="King Abdulaziz AB", loadoutid=4, n=4, db="EF2000 Typhoon" },
  { side="GCC", type="Aircraft", name="UAEAF F-16E (crated)", dbid=1071, base="Al Minhad AB", loadoutid=4, n=6, db="F-16E Blk 60 Desert Falcon" },
  { side="GCC", type="Facility", name="Patriot Riyadh", dbid=2508, lat=24.7500, lon=46.6000, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="GCC", type="Facility", name="Patriot Dhahran", dbid=2508, lat=26.2800, lon=50.1300, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="GCC", type="Facility", name="THAAD Riyadh", dbid=4466, lat=24.8500, lon=46.7500, db="SAM Bty (THAAD)" },
  { side="GCC", type="Facility", name="Patriot Abu Dhabi", dbid=2225, lat=24.4200, lon=54.4500, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="GCC", type="Facility", name="THAAD UAE", dbid=2347, lat=24.3500, lon=54.6200, db="SAM Bty (THAAD)" },
  { side="GCC", type="Facility", name="Patriot Doha", dbid=3180, lat=25.3000, lon=51.4800, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT])" },
  { side="GCC", type="Facility", name="THAAD Qatar", dbid=3181, lat=25.2200, lon=51.4000, db="SAM Bty (THAAD)" },
  { side="GCC", type="Facility", name="Patriot Kuwait City", dbid=3897, lat=29.3000, lon=47.9500, db="SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT/MSE])" },
  { side="GCC", type="Facility", name="Abqaiq Processing Plant", dbid=149, lat=25.9370, lon=49.6780, db="Structure (Oil Refinery)" },
  { side="GCC", type="Facility", name="Abqaiq Tank Farm", dbid=76, lat=25.9450, lon=49.6650, db="Diesel (750k Liter Tank)" },
  { side="GCC", type="Facility", name="Ras Tanura Refinery", dbid=149, lat=26.6400, lon=50.1500, db="Structure (Oil Refinery)" },
  { side="GCC", type="Facility", name="Ras Tanura Terminal", dbid=76, lat=26.6800, lon=50.1400, db="Diesel (750k Liter Tank)" },
  { side="GCC", type="Facility", name="Juaymah Terminal", dbid=76, lat=26.8400, lon=49.9300, db="Diesel (750k Liter Tank)" },
  { side="GCC", type="Facility", name="East-West Pipeline PS-1", dbid=17, lat=25.9000, lon=49.5000, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="East-West Pipeline PS-3", dbid=17, lat=24.9800, lon=47.6200, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="Khurais Field", dbid=702, lat=25.0700, lon=48.2000, db="Structure (Oil Well)" },
  { side="GCC", type="Facility", name="Shaybah Field", dbid=702, lat=22.5100, lon=53.9700, db="Structure (Oil Well)" },
  { side="GCC", type="Facility", name="Ruwais Refinery", dbid=149, lat=24.1000, lon=52.7300, db="Structure (Oil Refinery)" },
  { side="GCC", type="Facility", name="Fujairah Terminal", dbid=76, lat=25.1700, lon=56.3300, db="Diesel (750k Liter Tank)" },
  { side="GCC", type="Facility", name="Mina al-Ahmadi Refinery", dbid=149, lat=29.0700, lon=48.1400, db="Structure (Oil Refinery)" },
  { side="GCC", type="Facility", name="Sitra Refinery", dbid=149, lat=26.1500, lon=50.6100, db="Structure (Oil Refinery)" },
  { side="GCC", type="Facility", name="Ras Laffan LNG", dbid=149, lat=25.9100, lon=51.5500, db="Structure (Oil Refinery)" },
  { side="GCC", type="Facility", name="Ras Al-Khair Power and Desal", dbid=598, lat=27.4800, lon=49.2400, db="Structure (Power Station - Gas)" },
  { side="GCC", type="Facility", name="Ras Al-Khair Desal Intake", dbid=17, lat=27.4720, lon=49.2480, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="Jubail Power and Desal", dbid=598, lat=27.0300, lon=49.5900, db="Structure (Power Station - Gas)" },
  { side="GCC", type="Facility", name="Jubail Desal Intake", dbid=17, lat=27.0220, lon=49.5980, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="Jebel Ali Power and Desal", dbid=598, lat=24.9900, lon=55.0800, db="Structure (Power Station - Gas)" },
  { side="GCC", type="Facility", name="Jebel Ali Desal Intake", dbid=17, lat=24.9820, lon=55.0880, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="Taweelah Power and Desal", dbid=598, lat=24.7800, lon=54.7000, db="Structure (Power Station - Gas)" },
  { side="GCC", type="Facility", name="Taweelah Desal Intake", dbid=17, lat=24.7720, lon=54.7080, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="Ras Abu Fontas Power and Desal", dbid=598, lat=25.2000, lon=51.6000, db="Structure (Power Station - Gas)" },
  { side="GCC", type="Facility", name="Ras Abu Fontas Desal Intake", dbid=17, lat=25.1920, lon=51.6080, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="Az-Zour Power and Desal", dbid=598, lat=28.7200, lon=48.3600, db="Structure (Power Station - Gas)" },
  { side="GCC", type="Facility", name="Az-Zour Desal Intake", dbid=17, lat=28.7120, lon=48.3680, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="Al Hidd Power and Desal", dbid=598, lat=26.2050, lon=50.6550, db="Structure (Power Station - Gas)" },
  { side="GCC", type="Facility", name="Al Hidd Desal Intake", dbid=17, lat=26.1970, lon=50.6630, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="Riyadh PP9 Power Plant", dbid=598, lat=24.6000, lon=46.8500, db="Structure (Power Station - Gas)" },
  { side="GCC", type="Facility", name="Riyadh Grid Node North", dbid=164, lat=24.7700, lon=46.7400, db="Building (Electric Sub Station)" },
  { side="GCC", type="Facility", name="Riyadh Grid Node South", dbid=164, lat=24.7100, lon=46.6700, db="Building (Electric Sub Station)" },
  { side="GCC", type="Facility", name="Dubai Grid Node", dbid=164, lat=25.2000, lon=55.2700, db="Building (Electric Sub Station)" },
  { side="GCC", type="Facility", name="Abu Dhabi Grid Node", dbid=164, lat=24.4500, lon=54.4000, db="Building (Electric Sub Station)" },
  { side="GCC", type="Facility", name="Kuwait Grid Node", dbid=164, lat=29.3200, lon=47.9800, db="Building (Electric Sub Station)" },
  { side="GCC", type="Facility", name="Doha Grid Node", dbid=164, lat=25.2900, lon=51.5100, db="Building (Electric Sub Station)" },
  { side="GCC", type="Facility", name="Shoaiba Power and Desal", dbid=598, lat=20.6800, lon=39.5600, db="Structure (Power Station - Gas)" },
  { side="GCC", type="Facility", name="Shoaiba Desal Intake", dbid=17, lat=20.6700, lon=39.5500, db="Building (Pump House)" },
  { side="GCC", type="Facility", name="Jizan Refinery", dbid=149, lat=16.6600, lon=42.6500, db="Structure (Oil Refinery)" },
  { side="GCC", type="Facility", name="Jeddah North Bulk Plant", dbid=76, lat=21.4970, lon=39.2300, db="Diesel (750k Liter Tank)" },
  { side="GCC", type="Facility", name="Jeddah Grid Node", dbid=164, lat=21.5400, lon=39.2000, db="Building (Electric Sub Station)" },
  { side="Ansar Allah", type="Facility", name="Toofan Bn Dhamar", dbid=4663, lat=14.5500, lon=44.4000, db="SSM Bn (Toofan)" },
  { side="Ansar Allah", type="Facility", name="Wa'id-2 Bty Sanaa", dbid=4608, lat=15.3000, lon=44.1500, db="SSM Bty (Wa'id 2 [Shahed-136 Copy])" },
  { side="Ansar Allah", type="Facility", name="Hatem-2 Bn Hodeidah", dbid=4661, lat=14.8500, lon=43.1500, db="SSM Bn (Hatem-2 ASBM)" },
  { side="Ansar Allah", type="Facility", name="Burkan-3 Bn Saada", dbid=4659, lat=16.9500, lon=43.7500, db="SSM Bn (Burkan-3)" },
  { side="Ansar Allah", type="Facility", name="Burkan-3 Bn Sanaa", dbid=4659, lat=15.4000, lon=44.2500, db="SSM Bn (Burkan-3)" },
  { side="Ansar Allah", type="Facility", name="Quds-4 Bty Hajjah", dbid=4665, lat=15.7000, lon=43.6000, db="SSM Bty (Quds-4)" },
  { side="Ansar Allah", type="Facility", name="Wa'id-2 Bty Saada", dbid=4608, lat=16.9000, lon=43.8500, db="SSM Bty (Wa'id 2 [Shahed-136 Copy])" },
  { side="Hezbollah", type="Facility", name="M-600 Bn Bekaa North", dbid=2345, lat=34.0500, lon=36.2500, db="SSM Bn (M-600 Tashreen [Fateh 110/2 A-110A] TEL x 6)" },
  { side="Hezbollah", type="Facility", name="M-600 Bn Bekaa South", dbid=2345, lat=33.8500, lon=36.0000, db="SSM Bn (M-600 Tashreen [Fateh 110/2 A-110A] TEL x 6)" },
  { side="Hezbollah", type="Facility", name="Zelzal-2 Bn Hermel", dbid=4581, lat=34.3500, lon=36.4000, db="SSM Bn (Zelzal-2 [Mushak-200] TEL)" },
  { side="Hezbollah", type="Facility", name="Fajr-5 Bty Nabatieh", dbid=3792, lat=33.3800, lon=35.5000, db="Arty Bty (Fajr-5 MLRS x 6)" },
  { side="Hezbollah", type="Facility", name="Fajr-5 Bty Tyre", dbid=3792, lat=33.2500, lon=35.3000, db="Arty Bty (Fajr-5 MLRS x 6)" },
  { side="Hezbollah", type="Facility", name="Burkan-1 Bn Bint Jbeil", dbid=4657, lat=33.1200, lon=35.4300, db="SSM Bn (Burkan-1)" },
  { side="Hezbollah", type="Facility", name="Wa'id-1 Bty Baalbek", dbid=4607, lat=34.0000, lon=36.2000, db="SSM Bty (Wa'id 1 [Shahed-131 Copy])" },
  { side="Iraqi Militias", type="Facility", name="Wa'id-2 Bty Jurf al-Sakhar", dbid=4608, lat=32.8700, lon=44.1200, db="SSM Bty (Wa'id 2 [Shahed-136 Copy])" },
  { side="Iraqi Militias", type="Facility", name="Wa'id-2 Bty Al-Qaim", dbid=4608, lat=34.3700, lon=41.1000, db="SSM Bty (Wa'id 2 [Shahed-136 Copy])" },
  { side="Iraqi Militias", type="Facility", name="Wa'id-1 Bty Diyala", dbid=4607, lat=33.7500, lon=45.0000, db="SSM Bty (Wa'id 1 [Shahed-131 Copy])" },
  { side="Iraqi Militias", type="Facility", name="Burkan-1 Bn Basra", dbid=4657, lat=30.6000, lon=47.6500, db="SSM Bn (Burkan-1)" },
}

local LISTS = {}
LISTS.iran_launchers = { "Kheibar Shekan Bn Kermanshah", "Kheibar Shekan Bn Tabriz", "Kheibar Shekan Bn Khorramabad", "Kheibar Shekan Bn Isfahan", "Emad-3 Bn Khorramabad", "Emad-3 Bn Shiraz", "Haj Qasem Bn Kermanshah", "Haj Qasem Bn Hamadan", "Fattah-1 Bn Tabriz", "Fattah-1 Bn Isfahan", "Dezful Bn Dezful", "Dezful Bn Ahvaz", "Hoveyzeh Bn Ahvaz", "Hoveyzeh Bn Bushehr", "Shahed-136 Bty Bandar Abbas", "Shahed-136 Bty Jask", "Shahed-136 Bty Bushehr", "Shahed-136 Bty Ahvaz", "Shahed-136 Bty Shiraz", "Shahed-136 Bty Kermanshah", "Shahed-238 Bty Isfahan", "Shahed-238 Bty Kerman", "Zolfaghar Bn Bushehr", "Zolfaghar Bn Ahvaz", "Shahed-131 Bty Chabahar", "Shahed-131 Bty Bushehr", "Kermanshah Missile City", "Khorramabad Missile City", "Ghadr-F Bn Shiraz", "Ghadr-F Bn Kerman", "Paveh Bty Bandar Abbas", "Paveh Bty Bushehr", "Shahed-136 Bty Lar", "Shahed-136 Bty Bandar Lengeh", "Khalij Fars Bn Bandar Abbas", "Khalij Fars Bn Jask", "Khalij Fars Bn Chabahar", "Zolfaghar Basir Bn Minab", "Zolfaghar Basir Bn Kerman", "Hormuz-2 Bn Bandar Abbas", "Abu Mahdi Bn Jask", "Abu Mahdi Bn Bushehr", "Ghader Bn Qeshm", "Ghader Bn Sirik", "Ghader Bn Bandar Lengeh", "Khorramshahr-2 Bn Kermanshah", "Khorramshahr-2 Bn Semnan", "Fattah-2 Bn Kermanshah", "Fattah-2 Bn Tabriz", "Ghadr-F Bn Kermanshah", "Hoveyzeh Bn Kermanshah" }
LISTS.us_ad = { "Patriot Al Udeid", "Patriot Al Dhafra", "Patriot Prince Sultan", "Patriot Ali Al Salem", "Patriot Camp Arifjan", "Patriot Muwaffaq Salti", "Patriot NSA Bahrain", "THAAD Prince Sultan", "THAAD Nevatim (US Army)" }
LISTS.il_ad_low = { "Arrow 3 Palmachim", "Arrow 3 Negev", "David's Sling Center", "David's Sling North" }
LISTS.known_fixed = { "Al Udeid AB", "Al Dhafra AB", "Prince Sultan AB", "Ali Al Salem AB", "Ahmed Al Jaber AB", "Muwaffaq Salti AB", "Diego Garcia", "CENTCOM Forward HQ", "NSA Bahrain 5th Fleet HQ", "NSA Bahrain Port", "Camp Arifjan HQ", "Camp Buehring", "Patriot Al Udeid", "Patriot Al Dhafra", "Patriot Prince Sultan", "Patriot Ali Al Salem", "Patriot Camp Arifjan", "Patriot Muwaffaq Salti", "Patriot NSA Bahrain", "THAAD Prince Sultan", "THAAD Nevatim (US Army)", "Isfahan 8th TFB", "Hamadan 3rd TFB", "Tabriz 2nd TFB", "Bushehr 6th TFB", "Bandar Abbas 9th TFB", "Shiraz 7th TFB", "Dezful 4th TFB", "Pickaxe Mountain Portal North", "Pickaxe Mountain Portal South", "Natanz FEP", "Fordow FFEP", "Isfahan UCF", "Bushehr NPP", "IRGC HQ Tehran", "Khatam al-Anbiya Central HQ", "IRGC Aerospace Force HQ", "Tehran Government District", "Tehran Center", "Kermanshah Missile City", "Khorramabad Missile City", "Missile Storage Kermanshah", "Missile Storage Khorramabad", "Missile Storage Shiraz", "Najm-802 Radar Bandar Abbas", "Najm-802 Radar Bushehr", "Ghadir OTH Radar Garmsar", "Rezonans Radar Tehran", "Kharg Island Tanks North", "Kharg Island Tanks South", "Kharg Island Terminal", "Abadan Refinery", "Bandar Abbas Refinery", "Isfahan Refinery", "South Pars Gas Complex", "Damavand Power Plant", "Bandar Abbas Power Plant", "Tehran Grid Node", "Bandar Abbas Naval Base", "Bandar Abbas Sub Pens", "Nevatim AB", "Hatzerim AB", "Ramon AB", "Tel Nof AB", "Ramat David AB", "Arrow 3 Palmachim", "Arrow 3 Negev", "David's Sling Center", "David's Sling North", "Iron Dome Tel Aviv North", "Iron Dome Tel Aviv South", "Iron Dome Haifa", "Iron Dome Beersheba", "Iron Dome Galilee", "Patriot Israel Center", "Kirya IDF HQ Tel Aviv", "Tel Aviv Center", "Reading Power Station", "Orot Rabin Power Station", "Haifa Bazan Refinery", "Northern Command HQ Safed", "Eilat Port", "Sorek Desalination", "Jerusalem Government Quarter", "King Abdulaziz AB", "Al Minhad AB", "Patriot Riyadh", "Patriot Dhahran", "THAAD Riyadh", "Patriot Abu Dhabi", "THAAD UAE", "Patriot Doha", "THAAD Qatar", "Patriot Kuwait City", "Abqaiq Processing Plant", "Abqaiq Tank Farm", "Ras Tanura Refinery", "Ras Tanura Terminal", "Juaymah Terminal", "East-West Pipeline PS-1", "East-West Pipeline PS-3", "Khurais Field", "Shaybah Field", "Ruwais Refinery", "Fujairah Terminal", "Mina al-Ahmadi Refinery", "Sitra Refinery", "Ras Laffan LNG", "Ras Al-Khair Power and Desal", "Ras Al-Khair Desal Intake", "Jubail Power and Desal", "Jubail Desal Intake", "Jebel Ali Power and Desal", "Jebel Ali Desal Intake", "Taweelah Power and Desal", "Taweelah Desal Intake", "Ras Abu Fontas Power and Desal", "Ras Abu Fontas Desal Intake", "Az-Zour Power and Desal", "Az-Zour Desal Intake", "Al Hidd Power and Desal", "Al Hidd Desal Intake", "Riyadh PP9 Power Plant", "Riyadh Grid Node North", "Riyadh Grid Node South", "Dubai Grid Node", "Abu Dhabi Grid Node", "Kuwait Grid Node", "Doha Grid Node", "Shoaiba Power and Desal", "Shoaiba Desal Intake", "Jizan Refinery", "Jeddah North Bulk Plant", "Jeddah Grid Node", "M-600 Bn Bekaa North", "M-600 Bn Bekaa South", "Zelzal-2 Bn Hermel", "Fajr-5 Bty Nabatieh", "Fajr-5 Bty Tyre", "Burkan-1 Bn Bint Jbeil", "Wa'id-1 Bty Baalbek", "Wa'id-2 Bty Jurf al-Sakhar", "Wa'id-2 Bty Al-Qaim", "Wa'id-1 Bty Diyala", "Burkan-1 Bn Basra", "Bavar-373 Tehran", "Bavar-373 Isfahan", "Bavar-373 Bushehr", "S-300PMU2 Natanz", "S-300PMU2 Fordow", "Khordad-15 Bandar Abbas", "Khordad-15 Ahvaz", "Khordad-15 Kermanshah", "Khordad-3 Bn Tabriz", "Khordad-3 Bn Shiraz", "Kheibar Shekan Bn Kermanshah", "Kheibar Shekan Bn Tabriz", "Emad-3 Bn Khorramabad", "Fattah-1 Bn Tabriz" }

local created, kept, failed, moved = 0, 0, 0, 0
local fails = {}
local function exists(side, name)
  return g(function() return ScenEdit_GetUnit({ side = side, unitname = name }) end) ~= nil
end
local RINGS = { 0.01, 0.02, 0.04, 0.07 }
local DIRS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
local function try_add(t)
  return g(function() return ScenEdit_AddUnit(t) end)
end
local function add(row, name, idx)
  if exists(row.side, name) then kept = kept + 1 return end
  local t = { type = row.type, unitname = name, side = row.side, dbid = row.dbid }
  if row.loadoutid then t.loadoutid = row.loadoutid end
  if row.depth then t.depth = row.depth end
  if row.base then
    t.base = row.base
    local u = try_add(t)
    if u ~= nil then created = created + 1 return end
  else
    local la, lo = row.lat, row.lon
    if idx and idx > 1 then la = la + 0.004 * (idx - 1) lo = lo + 0.004 * (idx - 1) end
    t.latitude, t.longitude = la, lo
    local u = try_add(t)
    if u ~= nil then created = created + 1 return end
    local firstmsg = S(_errmsg_)
    for _, r in ipairs(RINGS) do
      for _, d in ipairs(DIRS) do
        t.latitude, t.longitude = la + d[1] * r, lo + d[2] * r
        u = try_add(t)
        if u ~= nil then
          created = created + 1 moved = moved + 1
          print(string.format("  MOVED %-34s %+.3f %+.3f deg (first try: %s)", name, d[1] * r, d[2] * r, firstmsg))
          return
        end
      end
    end
  end
  failed = failed + 1
  fails[#fails + 1] = string.format("%s | %s | %s | dbid %d | %s", row.side, row.type, name, row.dbid, S(_errmsg_))
end

for pass = 1, 2 do
  for _, row in ipairs(OOB) do
    local hosted = (row.base ~= nil)
    if (pass == 1 and not hosted) or (pass == 2 and hosted) then
      local n = row.n or 1
      if n == 1 then add(row, row.name, nil)
      else for i = 1, n do add(row, row.name .. " #" .. i, i) end end
    end
  end
end
print(string.format("created=%d  kept=%d  moved=%d  FAILED=%d", created, kept, moved, failed))
for _, f in ipairs(fails) do print("  FAILED " .. f) end

-- ---- conditions ---------------------------------------------------
local function setu(side, name, t)
  t.side = side t.unitname = name
  return g(function() return ScenEdit_SetUnit(t) end) ~= nil
end
local function readu(side, name)
  return g(function() return ScenEdit_GetUnit({ side = side, unitname = name }) end)
end
local function empty_mags(side, name)
  local u = readu(side, name)
  if u == nil then return "missing" end
  local ok = pcall(ScenEdit_ClearAllMagazines, { side = side, unitname = name })
  if not ok then ok = pcall(ScenEdit_ClearAllMagazines, { guid = u.guid }) end
  return ok and "cleared" or "NOT CLEARED"
end

print("US air defence: magazines emptied, crews Novice")
for _, nm in ipairs(LISTS.us_ad) do
  local m = empty_mags("United States", nm)
  setu("United States", nm, { proficiency = "Novice" })
  local u = readu("United States", nm)
  print(string.format("  %-28s mags=%-11s proficiency=%s", nm, m, S(u and u.proficiency)))
end
print("Israeli upper-tier defence: magazines emptied")
for _, nm in ipairs(LISTS.il_ad_low) do print(string.format("  %-28s mags=%s", nm, empty_mags("Israel", nm))) end

print("pre-war damage (the bases are already battered)")
for _, d in ipairs({ { "Al Udeid AB", 20 }, { "Ali Al Salem AB", 25 }, { "NSA Bahrain 5th Fleet HQ", 40 },
                     { "Muwaffaq Salti AB", 15 } }) do
  local ok = pcall(ScenEdit_SetUnitDamage, { side = "United States", unitname = d[1], dp = d[2] })
  print(string.format("  %-28s dp=%d -> %s", d[1], d[2], tostring(ok)))
end

local seen = 0
local SIDE_OF = {}
for _, row in ipairs(OOB) do if (row.n or 1) == 1 then SIDE_OF[row.name] = row.side end end
for _, nm in ipairs(LISTS.known_fixed) do
  local sd = SIDE_OF[nm]
  if sd and setu(sd, nm, { autodetectable = true }) then seen = seen + 1 end
end
print("fixed sites set auto-detectable: " .. seen .. " / " .. #LISTS.known_fixed)

-- ---- tally against the spec ----------------------------------------
local expect, have = {}, {}
for _, row in ipairs(OOB) do expect[row.side] = (expect[row.side] or 0) + (row.n or 1) end
for side, n in pairs(expect) do
  local sw = g(function() return VP_GetSide({ side = side }) end)
  local c = 0
  if sw and type(sw.units) == "table" then for _ in pairs(sw.units) do c = c + 1 end end
  have[side] = c
  print(string.format("  %-15s expected %3d  present %3d %s", side, n, c, (c < n) and ("<< SHORT BY " .. (n - c)) or ""))
end
print("RAG_NOTE: EDS 02 placement retries rejected facilities/ships on 0.01-0.07 deg rings and prints each move")
print("=== 02 DONE. Next: 03 ===")
