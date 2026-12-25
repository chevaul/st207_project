ST207 group project - neighbourhood data (green space, transport, crime, education)
All geometries are EWKT in British National Grid (SRID=27700), coordinates in metres.

greenspace/
  greenspace_function.csv      lookup of site types; counts_as_park = Public Park Or Garden, Playing Field
  greenspace_site.csv          OS Open Greenspace sites (TL+TQ, de-duplicated), London + 2 km buffer, whole sites kept
                               area_m2 is a generated column in the DB: leave it out of the COPY column list
  greenspace_access_point.csv  site entrances; site_id -> greenspace_site

transport/
  line.csv                     line_id, mode (TfL station data)
  station.csv                  TfL stations + National Rail-only stations (NaPTAN), London + 2 km buffer
  station_line.csv             station <-> line (many-to-many)
  station_entrance.csv         NaPTAN 490 entrances (TMU/RSE); link_method shows how each was linked
                               11 buffer-zone stations have no entrance: use station point for distance

crime/
  crime.csv.gz                 data.police.uk street crime, Met + City of London Police, Nov 2023 - Oct 2026
                               BTP excluded; duplicates removed; London LSOAs only; crime_id is a surrogate key
  crime_type.csv               lookup of crime types
  lsoa.csv                     London LSOA 2021 codes, names, borough
  lsoa_population.csv          ONS mid-year population per LSOA, 2022-2025

education/
  school.csv                   open London establishments (GIAS); is_state_mainstream flag
  ks2_result.csv               2024-25 KS2 results; status = published / SUPP / NE; results_urn = source URN
  ks4_result.csv               2024-25 KS4 results (Attainment 8; Progress 8 not published for 2024-25)

Still to add: TfL PTAL 2023; Elizabeth line opening dates (hand-entered, sourced).
Known issue: 13 London LSOAs show zero crime using police.uk LSOA codes - reassign crimes
spatially to LSOA 2021 boundaries once those are loaded.
