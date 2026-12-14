# Election Day Surprise - DBID audit against DB3000 v515

Every row checked type-namespaced against `cmo_platform_lookup_corrected.csv`; aircraft loadouts checked
against the 99,186 aircraft-to-loadout relations in `cmo_aircraft_loadouts.csv`. No hypothetical or deprecated
entries are used.

| Side | Type | Unit | Count | DBID | Database entry | Operator | Year | Loadout |
|---|---|---|---:|---:|---|---|---:|---:|
| United States | Facility | Al Udeid AB | 1 | 2413 | Single-Unit Airfield (3x 4000m+ Runways) | Generic / Generic | 0 |  |
| United States | Facility | Al Dhafra AB | 1 | 1996 | Single-Unit Airfield (2x 4000m+ Runways) | Generic / Generic | 0 |  |
| United States | Facility | Prince Sultan AB | 1 | 1996 | Single-Unit Airfield (2x 4000m+ Runways) | Generic / Generic | 0 |  |
| United States | Facility | Ali Al Salem AB | 1 | 430 | Single-Unit Airfield (2x 3201-4000m Runways) | Generic / Generic | 0 |  |
| United States | Facility | Ahmed Al Jaber AB | 1 | 430 | Single-Unit Airfield (2x 3201-4000m Runways) | Generic / Generic | 0 |  |
| United States | Facility | Muwaffaq Salti AB | 1 | 430 | Single-Unit Airfield (2x 3201-4000m Runways) | Generic / Generic | 0 |  |
| United States | Facility | Diego Garcia | 1 | 1592 | Single-Unit Airfield (1x 3201-4000m Runway) | Generic / Generic | 0 |  |
| United States | Facility | CENTCOM Forward HQ | 1 | 4142 | HQ | Generic / Generic | 0 |  |
| United States | Facility | NSA Bahrain 5th Fleet HQ | 1 | 2289 | Building (Large Government Building) | Generic / Generic | 0 |  |
| United States | Facility | NSA Bahrain Port | 1 | 2980 | Single-Unit Port | Generic / Generic | 0 |  |
| United States | Facility | Camp Arifjan HQ | 1 | 4142 | HQ | Generic / Generic | 0 |  |
| United States | Facility | Camp Buehring | 1 | 428 | Building (Barracks) | Generic / Generic | 0 |  |
| United States | Facility | 82nd Abn Plt Al Udeid #1 | 1 | 2962 | Inf Plt (Ranger Platoon) | United States / Army | 0 |  |
| United States | Facility | 82nd Abn Plt Al Udeid #2 | 1 | 2962 | Inf Plt (Ranger Platoon) | United States / Army | 0 |  |
| United States | Facility | 82nd Abn Plt Kuwait #1 | 1 | 2962 | Inf Plt (Ranger Platoon) | United States / Army | 0 |  |
| United States | Facility | 82nd Abn Plt Kuwait #2 | 1 | 2962 | Inf Plt (Ranger Platoon) | United States / Army | 0 |  |
| United States | Facility | Patriot Al Udeid | 1 | 294 | SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT]) | United States / Army | 2007 |  |
| United States | Facility | Patriot Al Dhafra | 1 | 294 | SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT]) | United States / Army | 2007 |  |
| United States | Facility | Patriot Prince Sultan | 1 | 294 | SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT]) | United States / Army | 2007 |  |
| United States | Facility | Patriot Ali Al Salem | 1 | 294 | SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT]) | United States / Army | 2007 |  |
| United States | Facility | Patriot Camp Arifjan | 1 | 294 | SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT]) | United States / Army | 2007 |  |
| United States | Facility | Patriot Muwaffaq Salti | 1 | 294 | SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT]) | United States / Army | 2007 |  |
| United States | Facility | Patriot NSA Bahrain | 1 | 294 | SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT]) | United States / Army | 2007 |  |
| United States | Facility | THAAD Prince Sultan | 1 | 2346 | SAM Bty (THAAD) | United States / Army | 2014 |  |
| United States | Facility | THAAD Nevatim (US Army) | 1 | 2346 | SAM Bty (THAAD) | United States / Army | 2014 |  |
| United States | Facility | RADR Team Al Udeid | 1 | 3730 | Command Post | Generic / Generic | 0 |  |
| United States | Facility | RADR Team Al Dhafra | 1 | 3730 | Command Post | Generic / Generic | 0 |  |
| United States | Facility | RADR Team Prince Sultan | 1 | 3730 | Command Post | Generic / Generic | 0 |  |
| United States | Facility | RADR Team Ali Al Salem | 1 | 3730 | Command Post | Generic / Generic | 0 |  |
| United States | Facility | RADR Team Muwaffaq Salti | 1 | 3730 | Command Post | Generic / Generic | 0 |  |
| United States | Aircraft | Al Udeid KC-135R | 6 | 7712 | KC-135R Stratotanker | United States / Air Force | 2020 | 19801 |
| United States | Aircraft | Al Udeid E-3G | 2 | 3853 | E-3G Sentry | United States / Air Force | 2015 | 8076 |
| United States | Aircraft | Al Udeid MQ-9A | 2 | 5595 | MQ-9A Reaper UAV | United States / Air Force | 2020 | 6214 |
| United States | Aircraft | Al Dhafra F-22A | 8 | 5952 | F-22A Raptor | United States / Air Force | 2021 | 4521 |
| United States | Aircraft | Al Dhafra F-35A CAP | 6 | 4876 | F-35A Lightning II | United States / Air Force | 2026 | 1836 |
| United States | Aircraft | Al Dhafra F-35A STRIKE | 6 | 4876 | F-35A Lightning II | United States / Air Force | 2026 | 1843 |
| United States | Aircraft | Al Dhafra KC-46A | 4 | 6620 | KC-46A Pegasus | United States / Air Force | 2024 | 18313 |
| United States | Aircraft | Al Dhafra MQ-9A | 4 | 5595 | MQ-9A Reaper UAV | United States / Air Force | 2020 | 6214 |
| United States | Aircraft | Prince Sultan F-16CM CAP | 6 | 4920 | F-16CM Blk 52 Falcon | United States / Air Force | 2019 | 11218 |
| United States | Aircraft | Al Udeid F-16CM SEAD | 6 | 4920 | F-16CM Blk 52 Falcon | United States / Air Force | 2019 | 12076 |
| United States | Aircraft | Prince Sultan KC-135R | 4 | 7712 | KC-135R Stratotanker | United States / Air Force | 2020 | 19801 |
| United States | Aircraft | Ahmed Al Jaber F-16CM CAP | 6 | 4920 | F-16CM Blk 52 Falcon | United States / Air Force | 2019 | 11218 |
| United States | Aircraft | Muwaffaq Salti F-15E JASSM | 8 | 5456 | F-15E Strike Eagle | United States / Air Force | 2022 | 29049 |
| United States | Aircraft | Prince Sultan F-15E GBU-28 | 4 | 5456 | F-15E Strike Eagle | United States / Air Force | 2022 | 6118 |
| United States | Aircraft | Muwaffaq Salti F-15E NUC | 2 | 5456 | F-15E Strike Eagle | United States / Air Force | 2022 | 32367 |
| United States | Aircraft | Diego Garcia B-2A MOP | 4 | 7744 | B-2A Spirit | United States / Air Force | 2025 | 17272 |
| United States | Aircraft | Diego Garcia B-2A JASSM | 2 | 7744 | B-2A Spirit | United States / Air Force | 2025 | 29971 |
| United States | Aircraft | Diego Garcia KC-135R | 4 | 7712 | KC-135R Stratotanker | United States / Air Force | 2020 | 19801 |
| United States | Ship | CVN-73 George Washington | 1 | 5167 | CVN 73 George Washington [Nimitz Class] | United States / Navy | 2024 |  |
| United States | Ship | CG-62 Robert Smalls | 1 | 5158 | CG 62 Robert Smalls [Ticonderoga Baseline 3] | United States / Navy | 2023 |  |
| United States | Ship | DDG-119 Delbert D. Black | 1 | 5139 | DDG 119 Delbert D. Black [Arleigh Burke Flight IIA Technology Insertion] | United States / Navy | 2023 |  |
| United States | Ship | DDG-116 Thomas Hudner | 1 | 5140 | DDG 116 Thomas Hudner [Arleigh Burke Flight IIA Technology Insertion] | United States / Navy | 2023 |  |
| United States | Aircraft | CVW-5 F/A-18E CAP | 4 | 5258 | F/A-18E Super Hornet Blk II | United States / Navy | 2025 | 28899 |
| United States | Aircraft | CVW-5 F/A-18E SEAD | 2 | 5258 | F/A-18E Super Hornet Blk II | United States / Navy | 2025 | 28900 |
| United States | Aircraft | CVW-5 F/A-18E ASuW | 2 | 5258 | F/A-18E Super Hornet Blk II | United States / Navy | 2025 | 28921 |
| United States | Aircraft | CVW-5 F/A-18F JSOW | 4 | 5257 | F/A-18F Super Hornet Blk II | United States / Navy | 2025 | 28863 |
| United States | Aircraft | CVW-5 VFA-147 F-35C CAP | 2 | 4872 | F-35C Lightning II | United States / Navy | 2025 | 10098 |
| United States | Aircraft | CVW-5 VFA-147 F-35C STRIKE | 2 | 4872 | F-35C Lightning II | United States / Navy | 2025 | 6945 |
| United States | Aircraft | CVW-5 EA-18G AARGM | 2 | 4518 | EA-18G Growler | United States / Navy | 2025 | 22927 |
| United States | Aircraft | CVW-5 EA-18G ECM | 1 | 4518 | EA-18G Growler | United States / Navy | 2025 | 22929 |
| United States | Aircraft | CVW-5 E-2D | 2 | 4293 | E-2D Advanced Hawkeye | United States / Navy | 2021 | 14629 |
| United States | Aircraft | CVW-5 MH-60R | 2 | 5338 | MH-60R Seahawk | United States / Navy | 2024 | 1101 |
| United States | Ship | CVN-77 George H.W. Bush | 1 | 3558 | CVN 77 George Bush [Nimitz Class] | United States / Navy | 2022 |  |
| United States | Ship | DDG-113 John Finn | 1 | 5141 | DDG 113 John Finn [Arleigh Burke Flight IIA Restart] | United States / Navy | 2023 |  |
| United States | Ship | DDG-87 Mason | 1 | 5137 | DDG 87 Mason [Arleigh Burke Flight IIA] | United States / Navy | 2023 |  |
| United States | Ship | DDG-88 Preble | 1 | 5138 | DDG 88 Preble [Arleigh Burke Flight IIA] | United States / Navy | 2023 |  |
| United States | Aircraft | CVW-7 F/A-18E CAP | 6 | 5258 | F/A-18E Super Hornet Blk II | United States / Navy | 2025 | 28899 |
| United States | Aircraft | CVW-7 F/A-18E SEAD | 2 | 5258 | F/A-18E Super Hornet Blk II | United States / Navy | 2025 | 28900 |
| United States | Aircraft | CVW-7 F/A-18E ASuW | 2 | 5258 | F/A-18E Super Hornet Blk II | United States / Navy | 2025 | 28921 |
| United States | Aircraft | CVW-7 F/A-18F JSOW | 4 | 5257 | F/A-18F Super Hornet Blk II | United States / Navy | 2025 | 28863 |
| United States | Aircraft | CVW-7 EA-18G AARGM | 2 | 4518 | EA-18G Growler | United States / Navy | 2025 | 22927 |
| United States | Aircraft | CVW-7 EA-18G ECM | 1 | 4518 | EA-18G Growler | United States / Navy | 2025 | 22929 |
| United States | Aircraft | CVW-7 E-2D | 2 | 4293 | E-2D Advanced Hawkeye | United States / Navy | 2021 | 14629 |
| United States | Aircraft | CVW-7 MH-60R | 2 | 5338 | MH-60R Seahawk | United States / Navy | 2024 | 1101 |
| United States | Ship | CVN-71 Theodore Roosevelt | 1 | 3552 | CVN 71 Theodore Roosevelt [Nimitz Class] | United States / Navy | 2023 |  |
| United States | Ship | DDG-125 Jack H. Lucas | 1 | 2718 | DDG 125 Jack H. Lucas [Arleigh Burke Flight III] | United States / Navy | 2023 |  |
| United States | Ship | DDG-85 McCampbell | 1 | 5135 | DDG 85 McCampbell [Arleigh Burke Flight IIA] | United States / Navy | 2023 |  |
| United States | Ship | DDG-91 Pinckney | 1 | 5168 | DDG 91 Pinckney [Arleigh Burke Flight IIA] | United States / Navy | 2025 |  |
| United States | Aircraft | CVW-9 F/A-18E CAP | 4 | 5258 | F/A-18E Super Hornet Blk II | United States / Navy | 2025 | 28899 |
| United States | Aircraft | CVW-9 F/A-18E SEAD | 2 | 5258 | F/A-18E Super Hornet Blk II | United States / Navy | 2025 | 28900 |
| United States | Aircraft | CVW-9 F/A-18E ASuW | 2 | 5258 | F/A-18E Super Hornet Blk II | United States / Navy | 2025 | 28921 |
| United States | Aircraft | CVW-9 F/A-18F JSOW | 4 | 5257 | F/A-18F Super Hornet Blk II | United States / Navy | 2025 | 28863 |
| United States | Aircraft | CVW-9 VFA-97 F-35C CAP | 2 | 4872 | F-35C Lightning II | United States / Navy | 2025 | 10098 |
| United States | Aircraft | CVW-9 VFA-97 F-35C STRIKE | 2 | 4872 | F-35C Lightning II | United States / Navy | 2025 | 6945 |
| United States | Aircraft | CVW-9 EA-18G AARGM | 2 | 4518 | EA-18G Growler | United States / Navy | 2025 | 22927 |
| United States | Aircraft | CVW-9 EA-18G ECM | 1 | 4518 | EA-18G Growler | United States / Navy | 2025 | 22929 |
| United States | Aircraft | CVW-9 E-2D | 2 | 4293 | E-2D Advanced Hawkeye | United States / Navy | 2021 | 14629 |
| United States | Aircraft | CVW-9 MH-60R | 2 | 5338 | MH-60R Seahawk | United States / Navy | 2024 | 1101 |
| United States | Ship | LHA-7 Tripoli | 1 | 3563 | LHA 6 America [Flight 0] | United States / Navy | 2022 |  |
| United States | Ship | LPD-28 Fort Lauderdale | 1 | 5042 | LPD 28 Fort Lauderdale [San Antonio Flight I] | United States / Navy | 2022 |  |
| United States | Ship | DDG-79 Oscar Austin | 1 | 5131 | DDG 79 Oscar Austin [Arleigh Burke Flight IIA] | United States / Navy | 2023 |  |
| United States | Aircraft | 31st MEU F-35B CAP | 4 | 3496 | F-35B Lightning II | United States / Marine Corps | 2025 | 10064 |
| United States | Aircraft | 31st MEU F-35B STRIKE | 4 | 3496 | F-35B Lightning II | United States / Marine Corps | 2025 | 30272 |
| United States | Aircraft | 31st MEU MV-22B | 4 | 5318 | MV-22B Osprey | United States / Marine Corps | 2024 | 809 |
| United States | Aircraft | 31st MEU AH-1Z | 2 | 4792 | AH-1Z Viper | United States / Marine Corps | 2022 | 13752 |
| United States | Ship | LHD-4 Boxer | 1 | 3560 | LHD 1 Wasp | United States / Navy | 2022 |  |
| United States | Ship | LPD-29 Richard M. McCool Jr. | 1 | 4300 | LPD 29 Richard M. McCool Jr. [San Antonio Flight I] | United States / Navy | 2024 |  |
| United States | Ship | DDG-103 Truxtun | 1 | 5166 | DDG 103 Truxtun [Arleigh Burke Flight IIA] | United States / Navy | 2021 |  |
| United States | Aircraft | 11th MEU F-35B CAP | 2 | 3496 | F-35B Lightning II | United States / Marine Corps | 2025 | 10064 |
| United States | Aircraft | 11th MEU F-35B STRIKE | 4 | 3496 | F-35B Lightning II | United States / Marine Corps | 2025 | 30272 |
| United States | Aircraft | 11th MEU MV-22B | 4 | 5318 | MV-22B Osprey | United States / Marine Corps | 2024 | 809 |
| United States | Aircraft | 11th MEU AH-1Z | 2 | 4792 | AH-1Z Viper | United States / Marine Corps | 2022 | 13752 |
| United States | Ship | LHD-8 Makin Island | 1 | 3562 | LHD 8 Makin Island [Wasp Class] | United States / Navy | 2022 |  |
| United States | Ship | DDG-81 Winston S. Churchill | 1 | 5169 | DDG 81 Winston S. Churchill [Arleigh Burke Flight IIA] | United States / Navy | 2025 |  |
| United States | Aircraft | 13th MEU F-35B CAP | 2 | 3496 | F-35B Lightning II | United States / Marine Corps | 2025 | 10064 |
| United States | Aircraft | 13th MEU F-35B STRIKE | 4 | 3496 | F-35B Lightning II | United States / Marine Corps | 2025 | 30272 |
| United States | Aircraft | 13th MEU MV-22B | 4 | 5318 | MV-22B Osprey | United States / Marine Corps | 2024 | 809 |
| United States | Aircraft | 13th MEU AH-1Z | 2 | 4792 | AH-1Z Viper | United States / Marine Corps | 2022 | 13752 |
| United States | Aircraft | 31st MEU CH-53E | 2 | 7608 | CH-53E Super Stallion | United States / Marine Corps | 2024 | 2785 |
| United States | Ship | DDG-72 Mahan | 1 | 5163 | DDG 72 Mahan [Arleigh Burke Flight II] | United States / Navy | 2022 |  |
| United States | Ship | DDG-51 Arleigh Burke | 1 | 5128 | DDG 51 Arleigh Burke [Flight I] | United States / Navy | 2023 |  |
| United States | Submarine | SSN-784 North Dakota | 1 | 828 | SSN 784 North Dakota [Virginia Blk III/IV] | United States / Navy | 2026 |  |
| United States | Submarine | SSN-774 Virginia | 1 | 830 | SSN 774 Virginia [Blk I/II] | United States / Navy | 2026 |  |
| United States | Ship | T-AO 205 John Lewis | 1 | 3521 | T-AO 205 John Lewis | United States / Navy | 2021 |  |
| Iran | Facility | Isfahan 8th TFB | 1 | 1996 | Single-Unit Airfield (2x 4000m+ Runways) | Generic / Generic | 0 |  |
| Iran | Facility | Hamadan 3rd TFB | 1 | 1996 | Single-Unit Airfield (2x 4000m+ Runways) | Generic / Generic | 0 |  |
| Iran | Facility | Tabriz 2nd TFB | 1 | 430 | Single-Unit Airfield (2x 3201-4000m Runways) | Generic / Generic | 0 |  |
| Iran | Facility | Bushehr 6th TFB | 1 | 430 | Single-Unit Airfield (2x 3201-4000m Runways) | Generic / Generic | 0 |  |
| Iran | Facility | Bandar Abbas 9th TFB | 1 | 430 | Single-Unit Airfield (2x 3201-4000m Runways) | Generic / Generic | 0 |  |
| Iran | Facility | Shiraz 7th TFB | 1 | 430 | Single-Unit Airfield (2x 3201-4000m Runways) | Generic / Generic | 0 |  |
| Iran | Facility | Dezful 4th TFB | 1 | 430 | Single-Unit Airfield (2x 3201-4000m Runways) | Generic / Generic | 0 |  |
| Iran | Aircraft | Isfahan F-14AM | 8 | 1312 | F-14A Tomcat [F-14AM] | Iran / Air Force | 2012 | 16981 |
| Iran | Aircraft | Tabriz MiG-29A | 6 | 1346 | MiG-29 Fulcrum A | Iran / Air Force | 1990 | 5281 |
| Iran | Aircraft | Bandar Abbas Su-24MK | 6 | 6740 | Su-24MK Fencer D | Iran / Air Force | 2023 | 1047 |
| Iran | Aircraft | Bushehr F-4E | 6 | 3896 | F-4E Phantom II | Iran / Air Force | 2015 | 414 |
| Iran | Aircraft | Bandar Abbas Mohajer-6 | 4 | 5022 | Mohajer-6 UAV | Iran / IRGC Navy | 2018 | 28102 |
| Iran | Facility | Pickaxe Mountain Portal North | 1 | 4703 | Underground Hardened Bunker | Generic / Generic | 0 |  |
| Iran | Facility | Pickaxe Mountain Portal South | 1 | 4703 | Underground Hardened Bunker | Generic / Generic | 0 |  |
| Iran | Facility | Natanz FEP | 1 | 2926 | Underground Hardened Bunker | Generic / Generic | 0 |  |
| Iran | Facility | Fordow FFEP | 1 | 2926 | Underground Hardened Bunker | Generic / Generic | 0 |  |
| Iran | Facility | Isfahan UCF | 1 | 115 | Building (Large) | Generic / Generic | 0 |  |
| Iran | Facility | Bushehr NPP | 1 | 48 | Building (Reactor) | Generic / Generic | 0 |  |
| Iran | Facility | IRGC HQ Tehran | 1 | 4142 | HQ | Generic / Generic | 0 |  |
| Iran | Facility | Khatam al-Anbiya Central HQ | 1 | 5 | Bunker (Large C3M) | Generic / Generic | 0 |  |
| Iran | Facility | IRGC Aerospace Force HQ | 1 | 100 | Bunker (Medium C3M) | Generic / Generic | 0 |  |
| Iran | Facility | Tehran Government District | 1 | 2289 | Building (Large Government Building) | Generic / Generic | 0 |  |
| Iran | Facility | Tehran Center | 1 | 115 | Building (Large) | Generic / Generic | 0 |  |
| Iran | Facility | Kheibar Shekan Bn Kermanshah | 1 | 3770 | SSM Bn (Kheibar Shekan TEL x 2) | Iran / IRGC Aerospace Force | 2022 |  |
| Iran | Facility | Kheibar Shekan Bn Tabriz | 1 | 3770 | SSM Bn (Kheibar Shekan TEL x 2) | Iran / IRGC Aerospace Force | 2022 |  |
| Iran | Facility | Kheibar Shekan Bn Khorramabad | 1 | 3770 | SSM Bn (Kheibar Shekan TEL x 2) | Iran / IRGC Aerospace Force | 2022 |  |
| Iran | Facility | Kheibar Shekan Bn Isfahan | 1 | 3770 | SSM Bn (Kheibar Shekan TEL x 2) | Iran / IRGC Aerospace Force | 2022 |  |
| Iran | Facility | Emad-3 Bn Khorramabad | 1 | 3771 | SSM Bn (Emad-3 [Ghadr-1/Shahab-3 Mod] TEL x 6) | Iran / IRGC Aerospace Force | 2022 |  |
| Iran | Facility | Emad-3 Bn Shiraz | 1 | 3771 | SSM Bn (Emad-3 [Ghadr-1/Shahab-3 Mod] TEL x 6) | Iran / IRGC Aerospace Force | 2022 |  |
| Iran | Facility | Haj Qasem Bn Kermanshah | 1 | 3768 | SSM Bn (Qasem [Zolfaghar Mod] TEL x 2) | Iran / IRGC Aerospace Force | 2020 |  |
| Iran | Facility | Haj Qasem Bn Hamadan | 1 | 3768 | SSM Bn (Qasem [Zolfaghar Mod] TEL x 2) | Iran / IRGC Aerospace Force | 2020 |  |
| Iran | Facility | Fattah-1 Bn Tabriz | 1 | 4534 | SSM Bn (Fattah-1 TEL x 6) | Iran / IRGC Aerospace Force | 2023 |  |
| Iran | Facility | Fattah-1 Bn Isfahan | 1 | 4534 | SSM Bn (Fattah-1 TEL x 6) | Iran / IRGC Aerospace Force | 2023 |  |
| Iran | Facility | Dezful Bn Dezful | 1 | 3767 | SSM Bn (Dezful [Zolfaghar Mod] TEL x 2) | Iran / IRGC Aerospace Force | 2019 |  |
| Iran | Facility | Dezful Bn Ahvaz | 1 | 3767 | SSM Bn (Dezful [Zolfaghar Mod] TEL x 2) | Iran / IRGC Aerospace Force | 2019 |  |
| Iran | Facility | Hoveyzeh Bn Ahvaz | 1 | 3790 | SSM Bn (Hoveyzeh [Soumar Mod] TEL x 4) | Iran / IRGC Aerospace Force | 2019 |  |
| Iran | Facility | Hoveyzeh Bn Bushehr | 1 | 3790 | SSM Bn (Hoveyzeh [Soumar Mod] TEL x 4) | Iran / IRGC Aerospace Force | 2019 |  |
| Iran | Facility | Shahed-136 Bty Bandar Abbas | 1 | 3665 | SSM Bty (Shahed-136) | Iran / IRGC Ground Forces | 2019 |  |
| Iran | Facility | Shahed-136 Bty Jask | 1 | 3665 | SSM Bty (Shahed-136) | Iran / IRGC Ground Forces | 2019 |  |
| Iran | Facility | Shahed-136 Bty Bushehr | 1 | 3665 | SSM Bty (Shahed-136) | Iran / IRGC Ground Forces | 2019 |  |
| Iran | Facility | Shahed-136 Bty Ahvaz | 1 | 3665 | SSM Bty (Shahed-136) | Iran / IRGC Ground Forces | 2019 |  |
| Iran | Facility | Shahed-136 Bty Shiraz | 1 | 3665 | SSM Bty (Shahed-136) | Iran / IRGC Ground Forces | 2019 |  |
| Iran | Facility | Shahed-136 Bty Kermanshah | 1 | 3665 | SSM Bty (Shahed-136) | Iran / IRGC Ground Forces | 2019 |  |
| Iran | Facility | Shahed-238 Bty Isfahan | 1 | 4516 | SSM Bty (Shahed-238) | Iran / IRGC Ground Forces | 2023 |  |
| Iran | Facility | Shahed-238 Bty Kerman | 1 | 4516 | SSM Bty (Shahed-238) | Iran / IRGC Ground Forces | 2023 |  |
| Iran | Facility | Zolfaghar Bn Bushehr | 1 | 3766 | SSM Bn (Zolfaghar [BM-700] TEL x 2) | Iran / IRGC Aerospace Force | 2016 |  |
| Iran | Facility | Zolfaghar Bn Ahvaz | 1 | 3766 | SSM Bn (Zolfaghar [BM-700] TEL x 2) | Iran / IRGC Aerospace Force | 2016 |  |
| Iran | Facility | Shahed-131 Bty Chabahar | 1 | 3743 | SSM Bty (Shahed-131) | Iran / IRGC Ground Forces | 2019 |  |
| Iran | Facility | Shahed-131 Bty Bushehr | 1 | 3743 | SSM Bty (Shahed-131) | Iran / IRGC Ground Forces | 2019 |  |
| Iran | Facility | Kermanshah Missile City | 1 | 3289 | SSM Barrage Silo (Emad [Ghadr-1/Shahab-3 Mod]) | Iran / IRGC Aerospace Force | 2020 |  |
| Iran | Facility | Khorramabad Missile City | 1 | 3289 | SSM Barrage Silo (Emad [Ghadr-1/Shahab-3 Mod]) | Iran / IRGC Aerospace Force | 2020 |  |
| Iran | Facility | Ghadr-F Bn Shiraz | 1 | 3772 | SSM Bn (Ghadr-F TEL x 6) | Iran / IRGC Aerospace Force | 2018 |  |
| Iran | Facility | Ghadr-F Bn Kerman | 1 | 3772 | SSM Bn (Ghadr-F TEL x 6) | Iran / IRGC Aerospace Force | 2018 |  |
| Iran | Facility | Paveh Bty Bandar Abbas | 1 | 4262 | SSM Bty (3x Paveh) | Iran / IRGC Aerospace Force | 2022 |  |
| Iran | Facility | Paveh Bty Bushehr | 1 | 4262 | SSM Bty (3x Paveh) | Iran / IRGC Aerospace Force | 2022 |  |
| Iran | Facility | Shahed-136 Bty Lar | 1 | 3665 | SSM Bty (Shahed-136) | Iran / IRGC Ground Forces | 2019 |  |
| Iran | Facility | Shahed-136 Bty Bandar Lengeh | 1 | 3665 | SSM Bty (Shahed-136) | Iran / IRGC Ground Forces | 2019 |  |
| Iran | Facility | Missile Storage Kermanshah | 1 | 1731 | Ammo Bunker (Mountain) | Generic / Generic | 0 |  |
| Iran | Facility | Missile Storage Khorramabad | 1 | 1731 | Ammo Bunker (Mountain) | Generic / Generic | 0 |  |
| Iran | Facility | Missile Storage Shiraz | 1 | 1731 | Ammo Bunker (Mountain) | Generic / Generic | 0 |  |
| Iran | Facility | Khalij Fars Bn Bandar Abbas | 1 | 3778 | SSM Bn (Khalij Fars [Fateh 110 Mod] ASBM TEL x 4) | Iran / IRGC Navy | 2014 |  |
| Iran | Facility | Khalij Fars Bn Jask | 1 | 3778 | SSM Bn (Khalij Fars [Fateh 110 Mod] ASBM TEL x 4) | Iran / IRGC Navy | 2014 |  |
| Iran | Facility | Khalij Fars Bn Chabahar | 1 | 3778 | SSM Bn (Khalij Fars [Fateh 110 Mod] ASBM TEL x 4) | Iran / IRGC Navy | 2014 |  |
| Iran | Facility | Zolfaghar Basir Bn Minab | 1 | 3789 | SSM Bn (Zolfaghar Basir ASBM TEL x 2) | Iran / IRGC Navy | 2020 |  |
| Iran | Facility | Zolfaghar Basir Bn Kerman | 1 | 3789 | SSM Bn (Zolfaghar Basir ASBM TEL x 2) | Iran / IRGC Navy | 2020 |  |
| Iran | Facility | Hormuz-2 Bn Bandar Abbas | 1 | 3788 | SSM Bn (Hormuz-2 ASBM TEL x 2) | Iran / IRGC Navy | 2014 |  |
| Iran | Facility | Abu Mahdi Bn Jask | 1 | 3791 | SSM Bn (Abu Mahdi [Hoveyzeh Mod] TEL x 4) | Iran / IRGC Navy | 2020 |  |
| Iran | Facility | Abu Mahdi Bn Bushehr | 1 | 3791 | SSM Bn (Abu Mahdi [Hoveyzeh Mod] TEL x 4) | Iran / IRGC Navy | 2020 |  |
| Iran | Facility | Ghader Bn Qeshm | 1 | 2212 | SSM Bn (Ghader) | Iran / Navy | 2013 |  |
| Iran | Facility | Ghader Bn Sirik | 1 | 2212 | SSM Bn (Ghader) | Iran / Navy | 2013 |  |
| Iran | Facility | Ghader Bn Bandar Lengeh | 1 | 2212 | SSM Bn (Ghader) | Iran / Navy | 2013 |  |
| Iran | Facility | Khorramshahr-2 Bn Kermanshah | 1 | 3774 | SSM Bn (Khorramshahr-2 [Hwasong-10 Mod] TEL x 2) | Iran / IRGC Aerospace Force | 2019 |  |
| Iran | Facility | Khorramshahr-2 Bn Semnan | 1 | 3774 | SSM Bn (Khorramshahr-2 [Hwasong-10 Mod] TEL x 2) | Iran / IRGC Aerospace Force | 2019 |  |
| Iran | Facility | Fattah-2 Bn Kermanshah | 1 | 4535 | SSM Bn (Fattah-2 TEL x 6) | Iran / IRGC Aerospace Force | 2023 |  |
| Iran | Facility | Fattah-2 Bn Tabriz | 1 | 4535 | SSM Bn (Fattah-2 TEL x 6) | Iran / IRGC Aerospace Force | 2023 |  |
| Iran | Facility | Ghadr-F Bn Kermanshah | 1 | 3772 | SSM Bn (Ghadr-F TEL x 6) | Iran / IRGC Aerospace Force | 2018 |  |
| Iran | Facility | Hoveyzeh Bn Kermanshah | 1 | 3790 | SSM Bn (Hoveyzeh [Soumar Mod] TEL x 4) | Iran / IRGC Aerospace Force | 2019 |  |
| Iran | Facility | Bavar-373 Tehran | 1 | 3229 | SAM Bty (Bavar-373) | Iran / Air Defense Force | 2019 |  |
| Iran | Facility | Bavar-373 Isfahan | 1 | 3229 | SAM Bty (Bavar-373) | Iran / Air Defense Force | 2019 |  |
| Iran | Facility | Bavar-373 Bushehr | 1 | 3229 | SAM Bty (Bavar-373) | Iran / Air Defense Force | 2019 |  |
| Iran | Facility | S-300PMU2 Natanz | 1 | 3013 | SAM Bn (SA-20b Gargoyle [S-300PMU-2 Favorit]) | Iran / Air Defense Force | 2016 |  |
| Iran | Facility | S-300PMU2 Fordow | 1 | 3013 | SAM Bn (SA-20b Gargoyle [S-300PMU-2 Favorit]) | Iran / Air Defense Force | 2016 |  |
| Iran | Facility | Khordad-15 Bandar Abbas | 1 | 3783 | SAM Bty (Khordad-15 [Talash Mod]) | Iran / Air Defense Force | 2021 |  |
| Iran | Facility | Khordad-15 Ahvaz | 1 | 3783 | SAM Bty (Khordad-15 [Talash Mod]) | Iran / Air Defense Force | 2021 |  |
| Iran | Facility | Khordad-15 Kermanshah | 1 | 3783 | SAM Bty (Khordad-15 [Talash Mod]) | Iran / Air Defense Force | 2021 |  |
| Iran | Facility | Khordad-3 Bn Tabriz | 1 | 3324 | SAM Bn (Khordad-3 [Raad Mod]) | Iran / IRGC Aerospace Force | 2016 |  |
| Iran | Facility | Khordad-3 Bn Shiraz | 1 | 3324 | SAM Bn (Khordad-3 [Raad Mod]) | Iran / IRGC Aerospace Force | 2016 |  |
| Iran | Facility | Tor-M1 Natanz | 1 | 3785 | SAM Plt (Dezful [Mod. 9K330 Tor-M1K Copy]) | Iran / IRGC Aerospace Force | 2021 |  |
| Iran | Facility | Tor-M1 Fordow | 1 | 3785 | SAM Plt (Dezful [Mod. 9K330 Tor-M1K Copy]) | Iran / IRGC Aerospace Force | 2021 |  |
| Iran | Facility | Tor-M1 Isfahan | 1 | 3785 | SAM Plt (Dezful [Mod. 9K330 Tor-M1K Copy]) | Iran / IRGC Aerospace Force | 2021 |  |
| Iran | Facility | Tor-M1 Bushehr NPP | 1 | 3785 | SAM Plt (Dezful [Mod. 9K330 Tor-M1K Copy]) | Iran / IRGC Aerospace Force | 2021 |  |
| Iran | Facility | Najm-802 Radar Bandar Abbas | 1 | 3236 | Radar (Najm-802 PESA) | Iran / Air Defense Force | 2015 |  |
| Iran | Facility | Najm-802 Radar Bushehr | 1 | 3236 | Radar (Najm-802 PESA) | Iran / Air Defense Force | 2015 |  |
| Iran | Facility | Ghadir OTH Radar Garmsar | 1 | 2611 | Radar (Ghadir OTH-B) | Iran / Air Defense Force | 2013 |  |
| Iran | Facility | Rezonans Radar Tehran | 1 | 3321 | Radar (Rezonans-NE OTH) | Iran / Air Defense Force | 2019 |  |
| Iran | Facility | Kharg Island Tanks North | 1 | 76 | Diesel (750k Liter Tank) | Generic / Generic | 0 |  |
| Iran | Facility | Kharg Island Tanks South | 1 | 76 | Diesel (750k Liter Tank) | Generic / Generic | 0 |  |
| Iran | Facility | Kharg Island Terminal | 1 | 2980 | Single-Unit Port | Generic / Generic | 0 |  |
| Iran | Facility | Abadan Refinery | 1 | 149 | Structure (Oil Refinery) | Generic / Generic | 0 |  |
| Iran | Facility | Bandar Abbas Refinery | 1 | 149 | Structure (Oil Refinery) | Generic / Generic | 0 |  |
| Iran | Facility | Isfahan Refinery | 1 | 149 | Structure (Oil Refinery) | Generic / Generic | 0 |  |
| Iran | Facility | South Pars Gas Complex | 1 | 149 | Structure (Oil Refinery) | Generic / Generic | 0 |  |
| Iran | Facility | Damavand Power Plant | 1 | 598 | Structure (Power Station - Gas) | Generic / Generic | 0 |  |
| Iran | Facility | Bandar Abbas Power Plant | 1 | 598 | Structure (Power Station - Gas) | Generic / Generic | 0 |  |
| Iran | Facility | Tehran Grid Node | 1 | 164 | Building (Electric Sub Station) | Generic / Generic | 0 |  |
| Iran | Facility | Bandar Abbas Naval Base | 1 | 2980 | Single-Unit Port | Generic / Generic | 0 |  |
| Iran | Facility | Bandar Abbas Sub Pens | 1 | 109 | Structure (Submarine Pens) | Generic / Generic | 0 |  |
| Iran | Ship | 76 Jamaran | 1 | 2550 | 76 Jamaran [Moudge Class] | Iran / Navy | 2015 |  |
| Iran | Ship | 78 Deylaman | 1 | 4898 | 78 Deylaman [Moudge Class] | Iran / Navy | 2023 |  |
| Iran | Ship | FS 313-01 Shahid Soleimani | 1 | 4538 | FS 313-01 Shahid Soleimani | Iran / IRGC Navy | 2023 |  |
| Iran | Ship | C 110-4 Shahid Bagheri | 1 | 4938 | C 110-4 Shahid Bagheri | Iran / IRGC Navy | 2024 |  |
| Iran | Ship | 441 Makran | 1 | 3769 | 441 Makran | Iran / Navy | 2021 |  |
| Iran | Ship | IRGCN Peykaap III #1 | 1 | 2098 | Peykaap III [Zolfaghar] | Iran / IRGC Navy | 2010 |  |
| Iran | Ship | IRGCN Peykaap III #2 | 1 | 2098 | Peykaap III [Zolfaghar] | Iran / IRGC Navy | 2010 |  |
| Iran | Ship | IRGCN Peykaap III #3 | 1 | 2098 | Peykaap III [Zolfaghar] | Iran / IRGC Navy | 2010 |  |
| Iran | Ship | IRGCN Peykaap III #4 | 1 | 2098 | Peykaap III [Zolfaghar] | Iran / IRGC Navy | 2010 |  |
| Iran | Ship | IRGCN Peykaap III #5 | 1 | 2098 | Peykaap III [Zolfaghar] | Iran / IRGC Navy | 2010 |  |
| Iran | Ship | IRGCN Peykaap III #6 | 1 | 2098 | Peykaap III [Zolfaghar] | Iran / IRGC Navy | 2010 |  |
| Iran | Ship | IRGCN Peykaap III #7 | 1 | 2098 | Peykaap III [Zolfaghar] | Iran / IRGC Navy | 2010 |  |
| Iran | Ship | IRGCN Peykaap III #8 | 1 | 2098 | Peykaap III [Zolfaghar] | Iran / IRGC Navy | 2010 |  |
| Iran | Ship | IRGCN Heidar #1 | 1 | 4114 | Heidar | Iran / IRGC Navy | 2020 |  |
| Iran | Ship | IRGCN Heidar #2 | 1 | 4114 | Heidar | Iran / IRGC Navy | 2020 |  |
| Iran | Ship | IRGCN Heidar #3 | 1 | 4114 | Heidar | Iran / IRGC Navy | 2020 |  |
| Iran | Ship | IRGCN Heidar #4 | 1 | 4114 | Heidar | Iran / IRGC Navy | 2020 |  |
| Iran | Ship | IRGCN Heidar #5 | 1 | 4114 | Heidar | Iran / IRGC Navy | 2020 |  |
| Iran | Ship | IRGCN Heidar #6 | 1 | 4114 | Heidar | Iran / IRGC Navy | 2020 |  |
| Iran | Submarine | 942 Ghadir #1 | 1 | 734 | 942 Ghadir [IS-120] | Iran / Navy | 2019 |  |
| Iran | Submarine | 942 Ghadir #2 | 1 | 734 | 942 Ghadir [IS-120] | Iran / Navy | 2019 |  |
| Iran | Submarine | 942 Ghadir #3 | 1 | 734 | 942 Ghadir [IS-120] | Iran / Navy | 2019 |  |
| Iran | Submarine | 942 Ghadir #4 | 1 | 734 | 942 Ghadir [IS-120] | Iran / Navy | 2019 |  |
| Iran | Submarine | 901 Taregh | 1 | 313 | 901 Taregh [PL-877EKM Kilo] | Iran / Navy | 1992 |  |
| Israel | Facility | Nevatim AB | 1 | 430 | Single-Unit Airfield (2x 3201-4000m Runways) | Generic / Generic | 0 |  |
| Israel | Facility | Hatzerim AB | 1 | 430 | Single-Unit Airfield (2x 3201-4000m Runways) | Generic / Generic | 0 |  |
| Israel | Facility | Ramon AB | 1 | 430 | Single-Unit Airfield (2x 3201-4000m Runways) | Generic / Generic | 0 |  |
| Israel | Facility | Tel Nof AB | 1 | 430 | Single-Unit Airfield (2x 3201-4000m Runways) | Generic / Generic | 0 |  |
| Israel | Facility | Ramat David AB | 1 | 430 | Single-Unit Airfield (2x 3201-4000m Runways) | Generic / Generic | 0 |  |
| Israel | Aircraft | Nevatim F-35I CAP | 4 | 4700 | F-35I Lightning II [Adir] | Israel / Air Force | 2025 | 17766 |
| Israel | Aircraft | Nevatim F-35I STRIKE | 4 | 4700 | F-35I Lightning II [Adir] | Israel / Air Force | 2025 | 30279 |
| Israel | Aircraft | Nevatim G550 Oron | 1 | 5625 | Gulfstream G550 AEW [Oron] | Israel / Air Force | 2021 | 8633 |
| Israel | Aircraft | Hatzerim F-15I SDB | 4 | 4776 | F-15I Eagle [Raam] | Israel / Air Force | 2020 | 12313 |
| Israel | Aircraft | Hatzerim F-15I GBU-28 | 4 | 4776 | F-15I Eagle [Raam] | Israel / Air Force | 2020 | 18157 |
| Israel | Aircraft | Ramon F-16I CAP | 4 | 4895 | F-16I Falcon [Sufa] | Israel / Air Force | 2018 | 18124 |
| Israel | Aircraft | Hatzerim F-15I ENERGY | 4 | 4776 | F-15I Eagle [Raam] | Israel / Air Force | 2020 | 22038 |
| Israel | Aircraft | Ramat David F-16I CAP | 4 | 4895 | F-16I Falcon [Sufa] | Israel / Air Force | 2018 | 18124 |
| Israel | Facility | Arrow 3 Palmachim | 1 | 2624 | SAM Bty (Arrow 3) | Israel / Army | 2014 |  |
| Israel | Facility | Arrow 3 Negev | 1 | 2624 | SAM Bty (Arrow 3) | Israel / Army | 2014 |  |
| Israel | Facility | David's Sling Center | 1 | 3175 | SAM Bty (David's Sling) | Israel / Army | 2017 |  |
| Israel | Facility | David's Sling North | 1 | 3175 | SAM Bty (David's Sling) | Israel / Army | 2017 |  |
| Israel | Facility | Iron Dome Tel Aviv North | 1 | 2607 | SAM Bty (Iron Dome) | Israel / Army | 2011 |  |
| Israel | Facility | Iron Dome Tel Aviv South | 1 | 2607 | SAM Bty (Iron Dome) | Israel / Army | 2011 |  |
| Israel | Facility | Iron Dome Haifa | 1 | 2607 | SAM Bty (Iron Dome) | Israel / Army | 2011 |  |
| Israel | Facility | Iron Dome Beersheba | 1 | 2607 | SAM Bty (Iron Dome) | Israel / Army | 2011 |  |
| Israel | Facility | Iron Dome Galilee | 1 | 2607 | SAM Bty (Iron Dome) | Israel / Army | 2011 |  |
| Israel | Facility | Patriot Israel Center | 1 | 1609 | SAM Bty (Patriot [PAC-2 GEM+]) | Israel / Army | 2010 |  |
| Israel | Facility | Jericho 3 Plt Sdot Micha A | 1 | 1554 | SSM Plt (Jericho 3 TEL) | Israel / Army | 2011 |  |
| Israel | Facility | Jericho 3 Plt Sdot Micha B | 1 | 1555 | SSM Plt (Jericho 3 TEL) | Israel / Army | 2011 |  |
| Israel | Facility | Kirya IDF HQ Tel Aviv | 1 | 4142 | HQ | Generic / Generic | 0 |  |
| Israel | Facility | Tel Aviv Center | 1 | 115 | Building (Large) | Generic / Generic | 0 |  |
| Israel | Facility | Reading Power Station | 1 | 598 | Structure (Power Station - Gas) | Generic / Generic | 0 |  |
| Israel | Facility | Orot Rabin Power Station | 1 | 3896 | Structure (Power Station - Coal) | Generic / Generic | 0 |  |
| Israel | Facility | Haifa Bazan Refinery | 1 | 149 | Structure (Oil Refinery) | Generic / Generic | 0 |  |
| Israel | Facility | Northern Command HQ Safed | 1 | 4142 | HQ | Generic / Generic | 0 |  |
| Israel | Facility | Eilat Port | 1 | 2980 | Single-Unit Port | Generic / Generic | 0 |  |
| Israel | Facility | Sorek Desalination | 1 | 17 | Building (Pump House) | Generic / Generic | 0 |  |
| Israel | Facility | Jerusalem Government Quarter | 1 | 2289 | Building (Large Government Building) | Generic / Generic | 0 |  |
| GCC | Facility | King Abdulaziz AB | 1 | 430 | Single-Unit Airfield (2x 3201-4000m Runways) | Generic / Generic | 0 |  |
| GCC | Facility | Al Minhad AB | 1 | 430 | Single-Unit Airfield (2x 3201-4000m Runways) | Generic / Generic | 0 |  |
| GCC | Aircraft | RSAF F-15SA (crated) | 6 | 2780 | F-15SA Eagle | Saudi Arabia / Royal Air Force | 2016 | 4 |
| GCC | Aircraft | RSAF Typhoon (crated) | 4 | 3892 | EF2000 Typhoon | Saudi Arabia / Royal Air Force | 2021 | 4 |
| GCC | Aircraft | UAEAF F-16E (crated) | 6 | 1071 | F-16E Blk 60 Desert Falcon | UAE / Air Force | 2006 | 4 |
| GCC | Facility | Patriot Riyadh | 1 | 2508 | SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT]) | Saudi Arabia / Army | 2017 |  |
| GCC | Facility | Patriot Dhahran | 1 | 2508 | SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT]) | Saudi Arabia / Army | 2017 |  |
| GCC | Facility | THAAD Riyadh | 1 | 4466 | SAM Bty (THAAD) | Saudi Arabia / Air Force | 2026 |  |
| GCC | Facility | Patriot Abu Dhabi | 1 | 2225 | SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT]) | UAE / Army | 2011 |  |
| GCC | Facility | THAAD UAE | 1 | 2347 | SAM Bty (THAAD) | UAE / Army | 2017 |  |
| GCC | Facility | Patriot Doha | 1 | 3180 | SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT]) | Qatar / Army | 2015 |  |
| GCC | Facility | THAAD Qatar | 1 | 3181 | SAM Bty (THAAD) | Qatar / Army | 2019 |  |
| GCC | Facility | Patriot Kuwait City | 1 | 3897 | SAM Bty (Patriot [PAC-2 GEM+, PAC-3 ERINT/MSE]) | Kuwait / Army | 2021 |  |
| GCC | Facility | Abqaiq Processing Plant | 1 | 149 | Structure (Oil Refinery) | Generic / Generic | 0 |  |
| GCC | Facility | Abqaiq Tank Farm | 1 | 76 | Diesel (750k Liter Tank) | Generic / Generic | 0 |  |
| GCC | Facility | Ras Tanura Refinery | 1 | 149 | Structure (Oil Refinery) | Generic / Generic | 0 |  |
| GCC | Facility | Ras Tanura Terminal | 1 | 76 | Diesel (750k Liter Tank) | Generic / Generic | 0 |  |
| GCC | Facility | Juaymah Terminal | 1 | 76 | Diesel (750k Liter Tank) | Generic / Generic | 0 |  |
| GCC | Facility | East-West Pipeline PS-1 | 1 | 17 | Building (Pump House) | Generic / Generic | 0 |  |
| GCC | Facility | East-West Pipeline PS-3 | 1 | 17 | Building (Pump House) | Generic / Generic | 0 |  |
| GCC | Facility | Khurais Field | 1 | 702 | Structure (Oil Well) | Generic / Generic | 0 |  |
| GCC | Facility | Shaybah Field | 1 | 702 | Structure (Oil Well) | Generic / Generic | 0 |  |
| GCC | Facility | Ruwais Refinery | 1 | 149 | Structure (Oil Refinery) | Generic / Generic | 0 |  |
| GCC | Facility | Fujairah Terminal | 1 | 76 | Diesel (750k Liter Tank) | Generic / Generic | 0 |  |
| GCC | Facility | Mina al-Ahmadi Refinery | 1 | 149 | Structure (Oil Refinery) | Generic / Generic | 0 |  |
| GCC | Facility | Sitra Refinery | 1 | 149 | Structure (Oil Refinery) | Generic / Generic | 0 |  |
| GCC | Facility | Ras Laffan LNG | 1 | 149 | Structure (Oil Refinery) | Generic / Generic | 0 |  |
| GCC | Facility | Ras Al-Khair Power and Desal | 1 | 598 | Structure (Power Station - Gas) | Generic / Generic | 0 |  |
| GCC | Facility | Ras Al-Khair Desal Intake | 1 | 17 | Building (Pump House) | Generic / Generic | 0 |  |
| GCC | Facility | Jubail Power and Desal | 1 | 598 | Structure (Power Station - Gas) | Generic / Generic | 0 |  |
| GCC | Facility | Jubail Desal Intake | 1 | 17 | Building (Pump House) | Generic / Generic | 0 |  |
| GCC | Facility | Jebel Ali Power and Desal | 1 | 598 | Structure (Power Station - Gas) | Generic / Generic | 0 |  |
| GCC | Facility | Jebel Ali Desal Intake | 1 | 17 | Building (Pump House) | Generic / Generic | 0 |  |
| GCC | Facility | Taweelah Power and Desal | 1 | 598 | Structure (Power Station - Gas) | Generic / Generic | 0 |  |
| GCC | Facility | Taweelah Desal Intake | 1 | 17 | Building (Pump House) | Generic / Generic | 0 |  |
| GCC | Facility | Ras Abu Fontas Power and Desal | 1 | 598 | Structure (Power Station - Gas) | Generic / Generic | 0 |  |
| GCC | Facility | Ras Abu Fontas Desal Intake | 1 | 17 | Building (Pump House) | Generic / Generic | 0 |  |
| GCC | Facility | Az-Zour Power and Desal | 1 | 598 | Structure (Power Station - Gas) | Generic / Generic | 0 |  |
| GCC | Facility | Az-Zour Desal Intake | 1 | 17 | Building (Pump House) | Generic / Generic | 0 |  |
| GCC | Facility | Al Hidd Power and Desal | 1 | 598 | Structure (Power Station - Gas) | Generic / Generic | 0 |  |
| GCC | Facility | Al Hidd Desal Intake | 1 | 17 | Building (Pump House) | Generic / Generic | 0 |  |
| GCC | Facility | Riyadh PP9 Power Plant | 1 | 598 | Structure (Power Station - Gas) | Generic / Generic | 0 |  |
| GCC | Facility | Riyadh Grid Node North | 1 | 164 | Building (Electric Sub Station) | Generic / Generic | 0 |  |
| GCC | Facility | Riyadh Grid Node South | 1 | 164 | Building (Electric Sub Station) | Generic / Generic | 0 |  |
| GCC | Facility | Dubai Grid Node | 1 | 164 | Building (Electric Sub Station) | Generic / Generic | 0 |  |
| GCC | Facility | Abu Dhabi Grid Node | 1 | 164 | Building (Electric Sub Station) | Generic / Generic | 0 |  |
| GCC | Facility | Kuwait Grid Node | 1 | 164 | Building (Electric Sub Station) | Generic / Generic | 0 |  |
| GCC | Facility | Doha Grid Node | 1 | 164 | Building (Electric Sub Station) | Generic / Generic | 0 |  |
| GCC | Facility | Shoaiba Power and Desal | 1 | 598 | Structure (Power Station - Gas) | Generic / Generic | 0 |  |
| GCC | Facility | Shoaiba Desal Intake | 1 | 17 | Building (Pump House) | Generic / Generic | 0 |  |
| GCC | Facility | Jizan Refinery | 1 | 149 | Structure (Oil Refinery) | Generic / Generic | 0 |  |
| GCC | Facility | Jeddah North Bulk Plant | 1 | 76 | Diesel (750k Liter Tank) | Generic / Generic | 0 |  |
| GCC | Facility | Jeddah Grid Node | 1 | 164 | Building (Electric Sub Station) | Generic / Generic | 0 |  |
| Ansar Allah | Facility | Toofan Bn Dhamar | 1 | 4663 | SSM Bn (Toofan) | Terrorists / Generic | 2023 |  |
| Ansar Allah | Facility | Wa'id-2 Bty Sanaa | 1 | 4608 | SSM Bty (Wa'id 2 [Shahed-136 Copy]) | Terrorists / Generic | 2023 |  |
| Ansar Allah | Facility | Hatem-2 Bn Hodeidah | 1 | 4661 | SSM Bn (Hatem-2 ASBM) | Terrorists / Generic | 2024 |  |
| Ansar Allah | Facility | Burkan-3 Bn Saada | 1 | 4659 | SSM Bn (Burkan-3) | Terrorists / Generic | 2019 |  |
| Ansar Allah | Facility | Burkan-3 Bn Sanaa | 1 | 4659 | SSM Bn (Burkan-3) | Terrorists / Generic | 2019 |  |
| Ansar Allah | Facility | Quds-4 Bty Hajjah | 1 | 4665 | SSM Bty (Quds-4) | Terrorists / Generic | 2022 |  |
| Ansar Allah | Facility | Wa'id-2 Bty Saada | 1 | 4608 | SSM Bty (Wa'id 2 [Shahed-136 Copy]) | Terrorists / Generic | 2023 |  |
| Hezbollah | Facility | M-600 Bn Bekaa North | 1 | 2345 | SSM Bn (M-600 Tashreen [Fateh 110/2 A-110A] TEL x 6) | Syria / Army | 2008 |  |
| Hezbollah | Facility | M-600 Bn Bekaa South | 1 | 2345 | SSM Bn (M-600 Tashreen [Fateh 110/2 A-110A] TEL x 6) | Syria / Army | 2008 |  |
| Hezbollah | Facility | Zelzal-2 Bn Hermel | 1 | 4581 | SSM Bn (Zelzal-2 [Mushak-200] TEL) | Syria / Army | 2012 |  |
| Hezbollah | Facility | Fajr-5 Bty Nabatieh | 1 | 3792 | Arty Bty (Fajr-5 MLRS x 6) | Iran / Army | 2017 |  |
| Hezbollah | Facility | Fajr-5 Bty Tyre | 1 | 3792 | Arty Bty (Fajr-5 MLRS x 6) | Iran / Army | 2017 |  |
| Hezbollah | Facility | Burkan-1 Bn Bint Jbeil | 1 | 4657 | SSM Bn (Burkan-1) | Terrorists / Generic | 2016 |  |
| Hezbollah | Facility | Wa'id-1 Bty Baalbek | 1 | 4607 | SSM Bty (Wa'id 1 [Shahed-131 Copy]) | Terrorists / Generic | 2023 |  |
| Iraqi Militias | Facility | Wa'id-2 Bty Jurf al-Sakhar | 1 | 4608 | SSM Bty (Wa'id 2 [Shahed-136 Copy]) | Terrorists / Generic | 2023 |  |
| Iraqi Militias | Facility | Wa'id-2 Bty Al-Qaim | 1 | 4608 | SSM Bty (Wa'id 2 [Shahed-136 Copy]) | Terrorists / Generic | 2023 |  |
| Iraqi Militias | Facility | Wa'id-1 Bty Diyala | 1 | 4607 | SSM Bty (Wa'id 1 [Shahed-131 Copy]) | Terrorists / Generic | 2023 |  |
| Iraqi Militias | Facility | Burkan-1 Bn Basra | 1 | 4657 | SSM Bn (Burkan-1) | Terrorists / Generic | 2016 |  |

## Substitutions and stand-ins

- **Diego Garcia** (1592): 1x 3201-4000m runway; B-2 forward operating location; also the scenario clock
- **82nd Abn Plt Al Udeid #1** (2962): Ranger Platoon template stands in for 82nd Airborne light infantry
- **82nd Abn Plt Al Udeid #2** (2962): Ranger Platoon template stands in for 82nd Airborne light infantry
- **82nd Abn Plt Kuwait #1** (2962): Ranger Platoon template stands in for 82nd Airborne light infantry
- **82nd Abn Plt Kuwait #2** (2962): Ranger Platoon template stands in for 82nd Airborne light infantry
- **THAAD Nevatim (US Army)** (2346): US Army THAAD battery deployed in Israel
- **RADR Team Al Udeid** (3730): Command Post template stands in for a RED HORSE / RADR runway repair team
- **RADR Team Al Dhafra** (3730): Command Post template stands in for a RED HORSE / RADR runway repair team
- **RADR Team Prince Sultan** (3730): Command Post template stands in for a RED HORSE / RADR runway repair team
- **RADR Team Ali Al Salem** (3730): Command Post template stands in for a RED HORSE / RADR runway repair team
- **RADR Team Muwaffaq Salti** (3730): Command Post template stands in for a RED HORSE / RADR runway repair team
- **Muwaffaq Salti F-15E NUC** (5456): nuclear alert pair: B61-12 loaded at build; mission inactive and nuclear doctrine NO until R7
- **LHA-7 Tripoli** (3563): America-class LHA-6 entry stands in for LHA-7 Tripoli (same class)
- **LHD-4 Boxer** (3560): Wasp-class LHD-1 entry stands in for LHD-4 Boxer (same class)
- **DDG-72 Mahan** (5163): Red Sea patrol; Houthi target from the moment the axis enters
- **Pickaxe Mountain Portal North** (4703): Kuh-e Kolang Gaz La; Underground Hardened Bunker template
- **Bushehr NPP** (48): no-strike: reactor
- **Kermanshah Missile City** (3289): SSM Barrage Silo (Emad): buried launch complex
- **Missile Storage Kermanshah** (1731): Ammo Bunker (Mountain)
- **Missile Storage Khorramabad** (1731): Ammo Bunker (Mountain)
- **Missile Storage Shiraz** (1731): Ammo Bunker (Mountain)
- **Tor-M1 Natanz** (3785): Dezful [Tor-M1K copy] point defence
- **Tor-M1 Fordow** (3785): Dezful [Tor-M1K copy] point defence
- **Tor-M1 Isfahan** (3785): Dezful [Tor-M1K copy] point defence
- **Tor-M1 Bushehr NPP** (3785): Dezful [Tor-M1K copy] point defence
- **Jericho 3 Plt Sdot Micha A** (1554): confirm on your end which of 1554/1555 carries the 1.0 MT warhead
- **RSAF F-15SA (crated)** (2780): Maintenance loadout = shrink-wrapped, unflyable
- **Ras Al-Khair Power and Desal** (598): Gas power station template; Gulf desal plants are co-sited power and water stations
- **Ras Al-Khair Desal Intake** (17): Building (Pump House) template for the seawater intake and RO halls
- **Jubail Power and Desal** (598): Gas power station template; Gulf desal plants are co-sited power and water stations
- **Jubail Desal Intake** (17): Building (Pump House) template for the seawater intake and RO halls
- **Jebel Ali Power and Desal** (598): Gas power station template; Gulf desal plants are co-sited power and water stations
- **Jebel Ali Desal Intake** (17): Building (Pump House) template for the seawater intake and RO halls
- **Taweelah Power and Desal** (598): Gas power station template; Gulf desal plants are co-sited power and water stations
- **Taweelah Desal Intake** (17): Building (Pump House) template for the seawater intake and RO halls
- **Ras Abu Fontas Power and Desal** (598): Gas power station template; Gulf desal plants are co-sited power and water stations
- **Ras Abu Fontas Desal Intake** (17): Building (Pump House) template for the seawater intake and RO halls
- **Az-Zour Power and Desal** (598): Gas power station template; Gulf desal plants are co-sited power and water stations
- **Az-Zour Desal Intake** (17): Building (Pump House) template for the seawater intake and RO halls
- **Al Hidd Power and Desal** (598): Gas power station template; Gulf desal plants are co-sited power and water stations
- **Al Hidd Desal Intake** (17): Building (Pump House) template for the seawater intake and RO halls
- **M-600 Bn Bekaa North** (2345): Syrian M-600 Tashreen (Fateh-110 copy) entry, as fielded by Hezbollah
- **Zelzal-2 Bn Hermel** (4581): Syrian Zelzal-2 entry, as fielded by Hezbollah
- **Fajr-5 Bty Nabatieh** (3792): Iranian Fajr-5 MLRS entry, as fielded by Hezbollah
- **Burkan-1 Bn Bint Jbeil** (4657): Burkan heavy rocket (Terrorist operator entry)
- **Wa'id-1 Bty Baalbek** (4607): Shahed-131 copy (Terrorist operator entry) for the drone units
- **Wa'id-2 Bty Jurf al-Sakhar** (4608): Shahed-copy drones and Burkan rockets (Terrorist operator entries)

## Reach without air refuelling

Air refuelling is off for every side. The v515 loadout default combat radius assumes an ideal profile and no
fighting; a playtest lost jets sent to 80 to 100 % of it and left others circling with nothing in reach.
So every strike group flies from one base (one sub-mission per base or carrier) and gets only the
targets within a share of its radius, measured great-circle from its base:

- 60 % by default
- 70 % for long-range Hi-Hi-Hi profiles with stand-off weapons (F-15E JASSM-ER, F-35I, F-15I SDB, F-15I ENERGY)
- 64 % for the GBU-28 F-15E and F-15I (Hi-Med-Hi)
- 80 % for the MQ-9A
- no limit for the B-2s (4000 nm) and the F-15E nuclear pair

The deep air defences no Gulf-based aircraft reaches go to the Tomahawks on R1 FULL: Bavar-373 Tehran and
Isfahan, S-300PMU2 Natanz and Fordow, Khordad-15 Ahvaz and Kermanshah, Khordad-3 Tabriz and the Isfahan,
Hamadan, Tabriz and Dezful fighter bases. Iranian launchers, ships and the B-2s get every target of their rung.
Every sub-mission with aircraft has at least one target in reach at build time (asserted by the generator).

| Sub-mission | Aircraft | Base | Loadout radius | Rule | Limit | In reach | Targets in reach |
|---|---|---|---|---|---|---|---|
| R1 DEAD AL DHAFRA | Al Dhafra F-35A STRIKE (6) | Al Dhafra AB | 585 nm (loadout 1843) | 60 % | 351 nm | 8 of 21 | Bandar Abbas 9th TFB, Bavar-373 Bushehr, Bushehr 6th TFB, Khordad-15 Bandar Abbas, Khordad-3 Bn Shiraz, Najm-802 Radar Bandar Abbas, Najm-802 Radar Bushehr, Shiraz 7th TFB |
| R1 DEAD AL UDEID | Al Udeid F-16CM SEAD (6) | Al Udeid AB | 425 nm (loadout 12076) | 60 % | 255 nm | 3 of 21 | Bavar-373 Bushehr, Bushehr 6th TFB, Najm-802 Radar Bushehr |
| R1 DEAD CVW-5 | CVW-5 F/A-18E SEAD (2) | CVN-73 George Washington | 660 nm (loadout 28900) | 60 % | 396 nm | 3 of 21 | Bandar Abbas 9th TFB, Khordad-15 Bandar Abbas, Najm-802 Radar Bandar Abbas |
| R1 DEAD CVW-5 | CVW-5 VFA-147 F-35C STRIKE (2) | CVN-73 George Washington | 615 nm (loadout 6945) | 60 % | 369 nm | 3 of 21 | Bandar Abbas 9th TFB, Khordad-15 Bandar Abbas, Najm-802 Radar Bandar Abbas |
| R1 DEAD CVW-5 | CVW-5 EA-18G AARGM (2) | CVN-73 George Washington | 550 nm (loadout 22927) | 60 % | 330 nm | 3 of 21 | Bandar Abbas 9th TFB, Khordad-15 Bandar Abbas, Najm-802 Radar Bandar Abbas |
| R1 DEAD CVW-7 | CVW-7 F/A-18E SEAD (2) | CVN-77 George H.W. Bush | 660 nm (loadout 28900) | 60 % | 396 nm | 3 of 21 | Bandar Abbas 9th TFB, Khordad-15 Bandar Abbas, Najm-802 Radar Bandar Abbas |
| R1 DEAD CVW-7 | CVW-7 EA-18G AARGM (2) | CVN-77 George H.W. Bush | 550 nm (loadout 22927) | 60 % | 330 nm | 3 of 21 | Bandar Abbas 9th TFB, Khordad-15 Bandar Abbas, Najm-802 Radar Bandar Abbas |
| R1 DEAD CVW-9 | CVW-9 F/A-18E SEAD (2) | CVN-71 Theodore Roosevelt | 660 nm (loadout 28900) | 60 % | 396 nm | 3 of 21 | Bandar Abbas 9th TFB, Khordad-15 Bandar Abbas, Najm-802 Radar Bandar Abbas |
| R1 DEAD CVW-9 | CVW-9 VFA-97 F-35C STRIKE (2) | CVN-71 Theodore Roosevelt | 615 nm (loadout 6945) | 60 % | 369 nm | 3 of 21 | Bandar Abbas 9th TFB, Khordad-15 Bandar Abbas, Najm-802 Radar Bandar Abbas |
| R1 DEAD CVW-9 | CVW-9 EA-18G AARGM (2) | CVN-71 Theodore Roosevelt | 550 nm (loadout 22927) | 60 % | 330 nm | 3 of 21 | Bandar Abbas 9th TFB, Khordad-15 Bandar Abbas, Najm-802 Radar Bandar Abbas |
| R1 NAVAL CVW-5 | CVW-5 F/A-18E ASuW (2) | CVN-73 George Washington | 525 nm (loadout 28921) | 60 % | 315 nm | 5 of 5 | 441 Makran, 76 Jamaran, 78 Deylaman, C 110-4 Shahid Bagheri, FS 313-01 Shahid Soleimani |
| R1 NAVAL CVW-7 | CVW-7 F/A-18E ASuW (2) | CVN-77 George H.W. Bush | 525 nm (loadout 28921) | 60 % | 315 nm | 5 of 5 | 441 Makran, 76 Jamaran, 78 Deylaman, C 110-4 Shahid Bagheri, FS 313-01 Shahid Soleimani |
| R1 NAVAL CVW-9 | CVW-9 F/A-18E ASuW (2) | CVN-71 Theodore Roosevelt | 525 nm (loadout 28921) | 60 % | 315 nm | 4 of 5 | 441 Makran, 76 Jamaran, 78 Deylaman, C 110-4 Shahid Bagheri |
| R1 COASTAL 31ST MEU | 31st MEU F-35B STRIKE (4) | LHA-7 Tripoli | 320 nm (loadout 30272) | 60 % | 192 nm | 9 of 11 | Abu Mahdi Bn Jask, Ghader Bn Bandar Lengeh, Ghader Bn Qeshm, Ghader Bn Sirik, Hormuz-2 Bn Bandar Abbas, Khalij Fars Bn Bandar Abbas, Khalij Fars Bn Chabahar, Khalij Fars Bn Jask, Zolfaghar Basir Bn Minab |
| R1 COASTAL 11TH MEU | 11th MEU F-35B STRIKE (4) | LHD-4 Boxer | 320 nm (loadout 30272) | 60 % | 192 nm | 3 of 11 | Abu Mahdi Bn Bushehr, Ghader Bn Bandar Lengeh, Ghader Bn Qeshm |
| R1 COASTAL 13TH MEU | 13th MEU F-35B STRIKE (4) | LHD-8 Makin Island | 320 nm (loadout 30272) | 60 % | 192 nm | 8 of 11 | Abu Mahdi Bn Jask, Ghader Bn Qeshm, Ghader Bn Sirik, Hormuz-2 Bn Bandar Abbas, Khalij Fars Bn Bandar Abbas, Khalij Fars Bn Chabahar, Khalij Fars Bn Jask, Zolfaghar Basir Bn Minab |
| R1 DEEP STRIKE F-15E | Muwaffaq Salti F-15E JASSM (8) | Muwaffaq Salti AB | 920 nm (loadout 29049) | 70 % | 644 nm | 8 of 12 | Emad-3 Bn Khorramabad, Fattah-1 Bn Tabriz, Kermanshah Missile City, Kheibar Shekan Bn Kermanshah, Kheibar Shekan Bn Tabriz, Khorramabad Missile City, Missile Storage Kermanshah, Missile Storage Khorramabad |
| R1 DEEP STRIKE B-2 | Diego Garcia B-2A JASSM (2) | Diego Garcia | 4000 nm (loadout 29971) | no limit |  | 12 of 12 | Emad-3 Bn Khorramabad, Fattah-1 Bn Tabriz, IRGC Aerospace Force HQ, IRGC HQ Tehran, Kermanshah Missile City, Khatam al-Anbiya Central HQ, Kheibar Shekan Bn Kermanshah, Kheibar Shekan Bn Tabriz, Khorramabad Missile City, Missile Storage Kermanshah, Missile Storage Khorramabad, Missile Storage Shiraz |
| R3 ENERGY F-15E | Prince Sultan F-15E GBU-28 (4) | Prince Sultan AB | 1050 nm (loadout 6118) | 64 % | 672 nm | 8 of 10 | Abadan Refinery, Bandar Abbas Power Plant, Bandar Abbas Refinery, Isfahan Refinery, Kharg Island Tanks North, Kharg Island Tanks South, Kharg Island Terminal, South Pars Gas Complex |
| R3 ENERGY CVW-5 | CVW-5 F/A-18F JSOW (4) | CVN-73 George Washington | 650 nm (loadout 28863) | 60 % | 390 nm | 2 of 10 | Bandar Abbas Power Plant, Bandar Abbas Refinery |
| R3 ENERGY CVW-7 | CVW-7 F/A-18F JSOW (4) | CVN-77 George H.W. Bush | 650 nm (loadout 28863) | 60 % | 390 nm | 2 of 10 | Bandar Abbas Power Plant, Bandar Abbas Refinery |
| R3 ENERGY CVW-9 | CVW-9 F/A-18F JSOW (4) | CVN-71 Theodore Roosevelt | 650 nm (loadout 28863) | 60 % | 390 nm | 2 of 10 | Bandar Abbas Power Plant, Bandar Abbas Refinery |
| R1 IAF F-35I | Nevatim F-35I STRIKE (4) | Nevatim AB | 1040 nm (loadout 30279) | 70 % | 728 nm | 11 of 28 | Emad-3 Bn Khorramabad, Fattah-1 Bn Tabriz, Kermanshah Missile City, Kheibar Shekan Bn Kermanshah, Kheibar Shekan Bn Tabriz, Khordad-15 Ahvaz, Khordad-15 Kermanshah, Khordad-3 Bn Tabriz, Khorramabad Missile City, Missile Storage Kermanshah, Missile Storage Khorramabad |
| R1 IAF F-15I SDB | Hatzerim F-15I SDB (4) | Hatzerim AB | 1300 nm (loadout 12313) | 70 % | 910 nm | 21 of 28 | Bavar-373 Bushehr, Bavar-373 Isfahan, Bavar-373 Tehran, Emad-3 Bn Khorramabad, Fattah-1 Bn Tabriz, IRGC Aerospace Force HQ, IRGC HQ Tehran, Kermanshah Missile City, Khatam al-Anbiya Central HQ, Kheibar Shekan Bn Kermanshah, Kheibar Shekan Bn Tabriz, Khordad-15 Ahvaz ... |
| R1 IAF F-15I GBU-28 | Hatzerim F-15I GBU-28 (4) | Hatzerim AB | 1050 nm (loadout 18157) | 64 % | 672 nm | 4 of 28 | Kermanshah Missile City, Kheibar Shekan Bn Kermanshah, Khordad-15 Kermanshah, Missile Storage Kermanshah |
| R2 F-4E STRIKE | Bushehr F-4E (6) | Bushehr 6th TFB | 490 nm (loadout 414) | 60 % | 294 nm | 14 of 41 | Ahmed Al Jaber AB, Al Udeid AB, Ali Al Salem AB, CENTCOM Forward HQ, Camp Arifjan HQ, Camp Buehring, NSA Bahrain 5th Fleet HQ, NSA Bahrain Port, Patriot Al Udeid, Patriot Ali Al Salem, Patriot Camp Arifjan, Patriot NSA Bahrain ... |
| R6 SU-24 STRIKE | Bandar Abbas Su-24MK (6) | Bandar Abbas 9th TFB | 540 nm (loadout 1047) | 60 % | 324 nm | 21 of 21 | CG-62 Robert Smalls, CVN-71 Theodore Roosevelt, CVN-73 George Washington, CVN-77 George H.W. Bush, DDG-103 Truxtun, DDG-113 John Finn, DDG-116 Thomas Hudner, DDG-119 Delbert D. Black, DDG-125 Jack H. Lucas, DDG-79 Oscar Austin, DDG-81 Winston S. Churchill, DDG-85 McCampbell ... |
| R3 IAF ENERGY STRIKE | Hatzerim F-15I ENERGY (4) | Hatzerim AB | 1175 nm (loadout 22038) | 70 % | 822 nm | 4 of 10 | Abadan Refinery, Kharg Island Tanks North, Kharg Island Tanks South, Kharg Island Terminal |

Order-of-battle changes behind this table: the Prince Sultan F-16CM SEAD squadron flies from Al Udeid
("Al Udeid F-16CM SEAD"; from Prince Sultan it reached nothing at 60 %). The GBU-28 F-15Es fly from Prince Sultan
("Prince Sultan F-15E GBU-28"; Kharg at 33 % of radius). The George H.W. Bush group moved 0.60 deg north and
1.20 deg west and the Theodore Roosevelt group 0.50 deg north and 2.10 deg west with their destroyers, so all
three air wings reach the Bandar Abbas group. The MEU F-35B STRIKE groups carry loadout 30272
(GBU-49/B Paveway II GPS/LGB, internal only, 320 nm), a valid v515 pairing for F-35B 3496 (USMC, 2025, not
hypothetical, not deprecated), for moving targets and boats. The EA-18G ECM jets left the strike missions for
CSG STANDOFF JAMMING (support, one aircraft per flight).

## Operator-nation notes (side differs from database operator; all deliberate)

- none
