-- seattle demo data
-- Fictional organizations, shelters and phone numbers (555-01xx) for the hackathon demo. All rows are marked is_demo.
insert into public.organizations (legal_name, org_type, website, public_phone, service_area, status, is_demo, created_by, agreed_at, proof)
values ('Demo: Emerald Shelter Alliance', 'nonprofit', 'https://example.org/emerald', '(206) 555-0100', 'Seattle', 'approved', true, null, now(), 'Demo organization: no verification performed.');
insert into public.organizations (legal_name, org_type, website, public_phone, service_area, status, is_demo, created_by, agreed_at, proof)
values ('Demo: Eastside & South County Shelter Services', 'government', 'https://example.org/eastside', '(425) 555-0100', 'East and South King County', 'approved', true, null, now(), 'Demo organization: no verification performed.');
insert into public.organizations (legal_name, org_type, website, public_phone, service_area, status, is_demo, created_by, agreed_at, proof)
values ('Demo: Harbor Faith Network', 'faith', 'https://example.org/harbor', '(206) 555-0150', 'Seattle', 'approved', true, null, now(), 'Demo organization: no verification performed.');
insert into public.organizations (legal_name, org_type, website, public_phone, service_area, status, is_demo, created_by, agreed_at, proof)
values ('Demo: Lake City Community Kitchen (application)', 'community', 'https://example.org/lakecity', '(206) 555-0170', 'North Seattle', 'submitted', true, null, now(), 'Demo organization: no verification performed.');
insert into public.organizations (legal_name, org_type, website, public_phone, service_area, status, is_demo, created_by, agreed_at, proof)
values ('Demo: Suspended Example Org', 'nonprofit', 'https://example.org/suspended', '(206) 555-0180', 'Seattle', 'suspended', true, null, now(), 'Demo organization: no verification performed.');
insert into public.shelters (id, org_id, name, address, city, zip, lat, lng, phone, landmark, bus_stop, bus_route, free_ride, directions,
  serves_men, serves_women, serves_families, serves_youth, serves_veterans, gender_policy, age_limits, children_policy, id_policy,
  checkout_time, cost, max_stay, curfew, meals, showers, bag_limits, main_rules, accepts_pets, pet_policy, wheelchair, languages,
  what_to_bring, approval, is_demo)
values ('00000000-0000-4000-8000-000000000001', (select id from public.organizations where legal_name = 'Demo: Emerald Shelter Alliance'), 'Pine Street Night Shelter', '1500 3rd Ave', 'Seattle', '98101', 47.6114, -122.3381,
  '(206) 555-0101', 'Across from Westlake Park', '3rd Ave & Pine St', 'Link light rail Westlake; Routes 7, 49', null, 'From Westlake station take the 3rd Ave exit and walk half a block south. Door is under the blue awning.',
  true, true, false, false, false, 'Separate men''s and women''s floors; all genders welcome on the floor that matches their identity.', 'Adults 18 and over', null, 'none',
  '7:00 AM', 'Free', '30 nights', '11:00 PM', 'Dinner and breakfast', 'Yes, evenings', 'Two bags', 'No alcohol or drugs on site. Lights out at 11 PM.', false, null,
  true, 'English, Spanish', 'Any ID if you have it
Medications
Phone charger', 'approved', true);
insert into public.shelter_hours (shelter_id, day, intake_start, intake_end) select '00000000-0000-4000-8000-000000000001', d, '18:00', '23:00' from generate_series(0, 6) d;
insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values ('00000000-0000-4000-8000-000000000001', 'men', 60, 7, 'beds', now() - interval '20 minutes', 'Demo manager');
insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values ('00000000-0000-4000-8000-000000000001', 'women', 30, 2, 'beds', now() - interval '50 minutes', 'Demo manager');
insert into public.shelters (id, org_id, name, address, city, zip, lat, lng, phone, landmark, bus_stop, bus_route, free_ride, directions,
  serves_men, serves_women, serves_families, serves_youth, serves_veterans, gender_policy, age_limits, children_policy, id_policy,
  checkout_time, cost, max_stay, curfew, meals, showers, bag_limits, main_rules, accepts_pets, pet_policy, wheelchair, languages,
  what_to_bring, approval, is_demo)
values ('00000000-0000-4000-8000-000000000002', (select id from public.organizations where legal_name = 'Demo: Emerald Shelter Alliance'), 'Pioneer Square Women''s Place', '210 S Washington St', 'Seattle', '98104', 47.6009, -122.332,
  '(206) 555-0102', 'Next to Occidental Square', 'Pioneer Square station', 'Link light rail; Routes 1, 14', null, 'Exit Pioneer Square station at Yesler Way, walk two blocks south on 2nd Ave, turn left on Washington St.',
  false, true, false, false, false, 'Women, including trans women', '18 and over', null, 'none',
  '8:00 AM', 'Free', 'No limit', 'None', 'Dinner', 'Yes', 'One large bag', 'Women and trans women only. Quiet hours after midnight.', true, 'Small dogs and cats in a carrier or on a leash',
  true, 'English, Spanish, Somali', 'Pet food if you have it
Medications', 'approved', true);
insert into public.shelter_hours (shelter_id, day, intake_start, intake_end) select '00000000-0000-4000-8000-000000000002', d, '19:00', '01:00' from generate_series(0, 6) d;
insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values ('00000000-0000-4000-8000-000000000002', 'women', 25, 3, 'beds', now() - interval '25 minutes', 'Demo manager');
insert into public.shelters (id, org_id, name, address, city, zip, lat, lng, phone, landmark, bus_stop, bus_route, free_ride, directions,
  serves_men, serves_women, serves_families, serves_youth, serves_veterans, gender_policy, age_limits, children_policy, id_policy,
  checkout_time, cost, max_stay, curfew, meals, showers, bag_limits, main_rules, accepts_pets, pet_policy, wheelchair, languages,
  what_to_bring, approval, is_demo)
values ('00000000-0000-4000-8000-000000000003', (select id from public.organizations where legal_name = 'Demo: Emerald Shelter Alliance'), 'Capitol Hill Family Rooms', '1720 E Olive Way', 'Seattle', '98102', 47.6185, -122.3255,
  '(206) 555-0103', 'Two blocks from Capitol Hill station', 'Capitol Hill station', 'Link light rail; Routes 8, 10', null, 'Leave Capitol Hill station by the Denny Way exit and walk west on Olive Way. Ring the family-entrance bell.',
  false, false, true, false, false, null, 'Parents 18+', 'Children of any age, including teenage boys', 'referral',
  'Rooms kept while enrolled', 'Free', '90 days', '9:30 PM', 'Three meals a day', 'Private bathrooms', 'Family belongings allowed', 'At least one parent stays with children at all times.', false, null,
  true, 'English, Spanish, Amharic', 'Referral from 211 or a caseworker
Children''s medicines
School papers if you have them', 'approved', true);
insert into public.shelter_hours (shelter_id, day, intake_start, intake_end) select '00000000-0000-4000-8000-000000000003', d, '16:00', '21:00' from generate_series(0, 6) d;
insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values ('00000000-0000-4000-8000-000000000003', 'families', 12, 0, 'rooms', now() - interval '35 minutes', 'Demo manager');
insert into public.shelters (id, org_id, name, address, city, zip, lat, lng, phone, landmark, bus_stop, bus_route, free_ride, directions,
  serves_men, serves_women, serves_families, serves_youth, serves_veterans, gender_policy, age_limits, children_policy, id_policy,
  checkout_time, cost, max_stay, curfew, meals, showers, bag_limits, main_rules, accepts_pets, pet_policy, wheelchair, languages,
  what_to_bring, approval, is_demo)
values ('00000000-0000-4000-8000-000000000004', (select id from public.organizations where legal_name = 'Demo: Emerald Shelter Alliance'), 'Belltown Overnight Mat Program', '2301 2nd Ave', 'Seattle', '98121', 47.6145, -122.3466,
  '(206) 555-0104', 'Corner of 2nd Ave & Bell St, by the red mural', '2nd Ave & Bell St', 'RapidRide D, E; Route 13', null, 'From 3rd Ave & Bell St walk one block west to 2nd Ave. Line forms on the Bell St side.',
  true, false, false, false, false, null, '18 and over', null, 'none',
  '6:30 AM', 'Free', 'Night by night', 'Doors close at 2 AM', 'Hot drink and snack', 'No', 'One bag, stored under the mat', 'First come, first served.', false, null,
  false, 'English', 'Warm layers
Phone charger', 'approved', true);
insert into public.shelter_hours (shelter_id, day, intake_start, intake_end) select '00000000-0000-4000-8000-000000000004', d, '21:00', '02:00' from generate_series(0, 6) d;
insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values ('00000000-0000-4000-8000-000000000004', 'men', 40, 12, 'beds', now() - interval '70 minutes', 'Demo manager');
insert into public.shelters (id, org_id, name, address, city, zip, lat, lng, phone, landmark, bus_stop, bus_route, free_ride, directions,
  serves_men, serves_women, serves_families, serves_youth, serves_veterans, gender_policy, age_limits, children_policy, id_policy,
  checkout_time, cost, max_stay, curfew, meals, showers, bag_limits, main_rules, accepts_pets, pet_policy, wheelchair, languages,
  what_to_bring, approval, is_demo)
values ('00000000-0000-4000-8000-000000000005', (select id from public.organizations where legal_name = 'Demo: Emerald Shelter Alliance'), 'U District Youth Shelter', '4516 University Way NE', 'Seattle', '98105', 47.6614, -122.3131,
  '(206) 555-0105', 'Above the bookstore on "The Ave"', 'U District station', 'Link light rail; Routes 45, 49', null, 'From U District station walk one block east to University Way and two blocks south. Side door on NE 45th St.',
  true, true, false, true, false, 'All genders', '18 to 24', null, 'none',
  '8:00 AM', 'Free', '14 nights, renewable', '10:30 PM', 'Dinner and breakfast', 'Yes', 'Two bags', 'Ages 18 to 24 only.', false, null,
  true, 'English, Spanish', 'Nothing required', 'approved', true);
insert into public.shelter_hours (shelter_id, day, intake_start, intake_end) select '00000000-0000-4000-8000-000000000005', d, '18:00', '22:00' from generate_series(0, 6) d;
insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values ('00000000-0000-4000-8000-000000000005', 'men', 10, 2, 'beds', now() - interval '300 minutes', 'Demo manager');
insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values ('00000000-0000-4000-8000-000000000005', 'women', 10, 4, 'beds', now() - interval '300 minutes', 'Demo manager');
insert into public.shelters (id, org_id, name, address, city, zip, lat, lng, phone, landmark, bus_stop, bus_route, free_ride, directions,
  serves_men, serves_women, serves_families, serves_youth, serves_veterans, gender_policy, age_limits, children_policy, id_policy,
  checkout_time, cost, max_stay, curfew, meals, showers, bag_limits, main_rules, accepts_pets, pet_policy, wheelchair, languages,
  what_to_bring, approval, is_demo)
values ('00000000-0000-4000-8000-000000000006', (select id from public.organizations where legal_name = 'Demo: Emerald Shelter Alliance'), 'Ballard Veterans House', '5320 Leary Ave NW', 'Seattle', '98107', 47.6672, -122.383,
  '(206) 555-0106', 'Behind the Ballard library', '15th Ave NW & NW Market St', 'RapidRide D; Route 44', null, 'From 15th & Market walk west on Market St, then left on Leary Ave. Green door.',
  true, true, false, false, true, 'All genders', '18 and over', null, 'id',
  'Not applicable', 'Free', '60 days', '10 PM', 'Three meals a day', 'Yes', 'Lockers provided', 'For veterans. Staff can help confirm service if you have no papers.', true, 'Service animals and dogs',
  true, 'English', 'DD-214 or VA card if you have one
Medications', 'approved', true);
insert into public.shelter_hours (shelter_id, day, intake_start, intake_end) select '00000000-0000-4000-8000-000000000006', d, '00:00', '00:00' from generate_series(0, 6) d;
insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values ('00000000-0000-4000-8000-000000000006', 'men', 16, 1, 'beds', now() - interval '900 minutes', 'Demo manager');
insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values ('00000000-0000-4000-8000-000000000006', 'women', 6, 2, 'beds', now() - interval '900 minutes', 'Demo manager');
insert into public.shelters (id, org_id, name, address, city, zip, lat, lng, phone, landmark, bus_stop, bus_route, free_ride, directions,
  serves_men, serves_women, serves_families, serves_youth, serves_veterans, gender_policy, age_limits, children_policy, id_policy,
  checkout_time, cost, max_stay, curfew, meals, showers, bag_limits, main_rules, accepts_pets, pet_policy, wheelchair, languages,
  what_to_bring, approval, is_demo)
values ('00000000-0000-4000-8000-000000000007', (select id from public.organizations where legal_name = 'Demo: Harbor Faith Network'), 'SoDo Harbor Shelter', '2700 1st Ave S', 'Seattle', '98134', 47.579, -122.3345,
  '(206) 555-0151', 'Near the stadiums, behind the warehouse with the anchor sign', 'SODO station', 'Link light rail; Route 21', null, 'From SODO station walk west on S Lander St to 1st Ave S, then two blocks north.',
  true, true, false, false, false, 'All genders; couples welcome', '18 and over', null, 'none',
  '7:30 AM', 'Free', 'No limit', '10 PM', 'Dinner', 'Yes', 'Carts can be parked inside', 'No weapons. Partners can stay together.', true, 'Dogs welcome, kennels on site',
  true, 'English, Spanish, Vietnamese', 'Leash and pet food if you have them', 'approved', true);
insert into public.shelter_hours (shelter_id, day, intake_start, intake_end) select '00000000-0000-4000-8000-000000000007', d, '17:00', '22:00' from generate_series(0, 6) d;
insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values ('00000000-0000-4000-8000-000000000007', 'men', 50, 0, 'beds', now() - interval '15 minutes', 'Demo manager');
insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values ('00000000-0000-4000-8000-000000000007', 'women', 20, 0, 'beds', now() - interval '15 minutes', 'Demo manager');
insert into public.shelters (id, org_id, name, address, city, zip, lat, lng, phone, landmark, bus_stop, bus_route, free_ride, directions,
  serves_men, serves_women, serves_families, serves_youth, serves_veterans, gender_policy, age_limits, children_policy, id_policy,
  checkout_time, cost, max_stay, curfew, meals, showers, bag_limits, main_rules, accepts_pets, pet_policy, wheelchair, languages,
  what_to_bring, approval, is_demo)
values ('00000000-0000-4000-8000-000000000008', (select id from public.organizations where legal_name = 'Demo: Harbor Faith Network'), 'Rainier Valley Family Center', '4860 Rainier Ave S', 'Seattle', '98118', 47.5594, -122.285,
  '(206) 555-0152', 'Next to Columbia City park', 'Columbia City station', 'Link light rail; Route 7', null, 'From Columbia City station walk four blocks east on S Edmunds St to Rainier Ave.',
  false, true, true, false, false, null, 'Parents 18+', 'Children under 18; boys over 12 welcome with family', 'none',
  '8:00 AM', 'Free', '45 days', '9 PM', 'Dinner and breakfast', 'Yes', 'Family belongings allowed', 'Families stay together in one room.', false, null,
  true, 'English, Somali, Tigrinya', 'Children''s medicines
Diapers if you have them (some on site)', 'approved', true);
insert into public.shelter_hours (shelter_id, day, intake_start, intake_end) select '00000000-0000-4000-8000-000000000008', d, '15:00', '20:00' from generate_series(0, 6) d;
insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values ('00000000-0000-4000-8000-000000000008', 'families', 8, 2, 'rooms', now() - interval '40 minutes', 'Demo manager');
insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values ('00000000-0000-4000-8000-000000000008', 'women', 10, 3, 'beds', now() - interval '40 minutes', 'Demo manager');
insert into public.shelters (id, org_id, name, address, city, zip, lat, lng, phone, landmark, bus_stop, bus_route, free_ride, directions,
  serves_men, serves_women, serves_families, serves_youth, serves_veterans, gender_policy, age_limits, children_policy, id_policy,
  checkout_time, cost, max_stay, curfew, meals, showers, bag_limits, main_rules, accepts_pets, pet_policy, wheelchair, languages,
  what_to_bring, approval, is_demo)
values ('00000000-0000-4000-8000-000000000009', (select id from public.organizations where legal_name = 'Demo: Harbor Faith Network'), 'Harbor Faith Overflow (proposed)', '600 S Jackson St', 'Seattle', '98104', 47.599, -122.327,
  '(206) 555-0153', null, null, null, null, null,
  true, false, false, false, false, null, null, null, 'none',
  null, null, null, null, null, null, null, null, null, null,
  null, null, null, 'proposed', true);
insert into public.shelter_hours (shelter_id, day, intake_start, intake_end) select '00000000-0000-4000-8000-000000000009', d, '20:00', '23:00' from generate_series(0, 6) d;
insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values ('00000000-0000-4000-8000-000000000009', 'men', 30, 30, 'beds', now() - interval '10 minutes', 'Demo manager');
insert into public.shelters (id, org_id, name, address, city, zip, lat, lng, phone, landmark, bus_stop, bus_route, free_ride, directions,
  serves_men, serves_women, serves_families, serves_youth, serves_veterans, gender_policy, age_limits, children_policy, id_policy,
  checkout_time, cost, max_stay, curfew, meals, showers, bag_limits, main_rules, accepts_pets, pet_policy, wheelchair, languages,
  what_to_bring, approval, is_demo)
values ('00000000-0000-4000-8000-000000000010', (select id from public.organizations where legal_name = 'Demo: Eastside & South County Shelter Services'), 'Bellevue Eastside Shelter', '13620 SE Eastgate Way', 'Bellevue', '98005', 47.579, -122.159,
  '(425) 555-0101', 'Near Eastgate Park & Ride', 'Eastgate Park & Ride', 'Routes 245, 554', 'Free Metro ticket from any Eastside library desk', 'From the Eastgate Park & Ride walk east along SE Eastgate Way for 5 minutes.',
  true, false, false, false, false, null, '18 and over', null, 'none',
  '7:00 AM', 'Free', 'No limit', '10 PM', 'Dinner', 'Yes', 'Two bags', 'Sober on arrival.', false, null,
  true, 'English, Spanish, Russian', 'Nothing required', 'approved', true);
insert into public.shelter_hours (shelter_id, day, intake_start, intake_end) select '00000000-0000-4000-8000-000000000010', d, '19:00', '22:00' from generate_series(0, 6) d;
insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values ('00000000-0000-4000-8000-000000000010', 'men', 100, 18, 'beds', now() - interval '45 minutes', 'Demo manager');
insert into public.shelters (id, org_id, name, address, city, zip, lat, lng, phone, landmark, bus_stop, bus_route, free_ride, directions,
  serves_men, serves_women, serves_families, serves_youth, serves_veterans, gender_policy, age_limits, children_policy, id_policy,
  checkout_time, cost, max_stay, curfew, meals, showers, bag_limits, main_rules, accepts_pets, pet_policy, wheelchair, languages,
  what_to_bring, approval, is_demo)
values ('00000000-0000-4000-8000-000000000011', (select id from public.organizations where legal_name = 'Demo: Eastside & South County Shelter Services'), 'Kent Family Shelter', '220 4th Ave S', 'Kent', '98032', 47.3809, -122.2348,
  '(253) 555-0101', 'Across from Kent Station', 'Kent Station', 'Sounder; Routes 150, 160', null, 'From Kent Station cross 1st Ave and walk two blocks east.',
  false, false, true, false, false, null, 'Parents 18+', 'Children under 18', 'id_or_referral',
  'Rooms kept while enrolled', 'Free', '90 days', '9 PM', 'Three meals a day', 'Yes', 'Family belongings allowed', 'Families with children under 18.', false, null,
  true, 'English, Spanish, Ukrainian', 'ID or a referral
Children''s medicines', 'approved', true);
insert into public.shelter_hours (shelter_id, day, intake_start, intake_end) select '00000000-0000-4000-8000-000000000011', d, '16:00', '20:00' from generate_series(0, 6) d;
insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values ('00000000-0000-4000-8000-000000000011', 'families', 10, 1, 'rooms', now() - interval '100 minutes', 'Demo manager');
insert into public.shelters (id, org_id, name, address, city, zip, lat, lng, phone, landmark, bus_stop, bus_route, free_ride, directions,
  serves_men, serves_women, serves_families, serves_youth, serves_veterans, gender_policy, age_limits, children_policy, id_policy,
  checkout_time, cost, max_stay, curfew, meals, showers, bag_limits, main_rules, accepts_pets, pet_policy, wheelchair, languages,
  what_to_bring, approval, is_demo)
values ('00000000-0000-4000-8000-000000000012', (select id from public.organizations where legal_name = 'Demo: Eastside & South County Shelter Services'), 'Renton Women''s Shelter', '1010 S 2nd St', 'Renton', '98057', 47.48, -122.209,
  '(425) 555-0102', 'Next to the Renton Transit Center', 'Renton Transit Center', 'RapidRide F; Route 101', null, 'From the transit center walk one block west on S 2nd St.',
  false, true, false, false, false, 'Women, including trans women', '18 and over', null, 'none',
  '7:30 AM', 'Free', '30 nights', '11 PM', 'Dinner and breakfast', 'Yes', 'Two bags', 'Women only.', true, 'Cats and small dogs',
  false, 'English', 'Medications', 'approved', true);
insert into public.shelter_hours (shelter_id, day, intake_start, intake_end) select '00000000-0000-4000-8000-000000000012', d, '18:00', '23:00' from generate_series(0, 6) d;
insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values ('00000000-0000-4000-8000-000000000012', 'women', 24, 6, 'beds', now() - interval '800 minutes', 'Demo manager');
insert into public.shelters (id, org_id, name, address, city, zip, lat, lng, phone, landmark, bus_stop, bus_route, free_ride, directions,
  serves_men, serves_women, serves_families, serves_youth, serves_veterans, gender_policy, age_limits, children_policy, id_policy,
  checkout_time, cost, max_stay, curfew, meals, showers, bag_limits, main_rules, accepts_pets, pet_policy, wheelchair, languages,
  what_to_bring, approval, is_demo)
values ('00000000-0000-4000-8000-000000000013', (select id from public.organizations where legal_name = 'Demo: Suspended Example Org'), 'Suspended Org Shelter (hidden)', '100 Example St', 'Seattle', '98101', 47.61, -122.34,
  '(206) 555-0181', null, null, null, null, null,
  true, true, false, false, false, null, null, null, 'none',
  null, null, null, null, null, null, null, null, null, null,
  null, null, null, 'approved', true);
insert into public.shelter_hours (shelter_id, day, intake_start, intake_end) select '00000000-0000-4000-8000-000000000013', d, '18:00', '22:00' from generate_series(0, 6) d;
insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values ('00000000-0000-4000-8000-000000000013', 'men', 20, 20, 'beds', now() - interval '5 minutes', 'Demo manager');
insert into public.memberships (org_id, invite_email, display_name, role) values ((select id from public.organizations where legal_name = 'Demo: Emerald Shelter Alliance'), 'demo.admin@example.org', 'Dana (demo admin)', 'admin');
insert into public.memberships (org_id, invite_email, display_name, role) values ((select id from public.organizations where legal_name = 'Demo: Emerald Shelter Alliance'), 'demo.manager1@example.org', 'Marco (demo manager)', 'manager');
insert into public.assignments (membership_id, shelter_id) select id, '00000000-0000-4000-8000-000000000001' from public.memberships where invite_email = 'demo.manager1@example.org';
insert into public.assignments (membership_id, shelter_id) select id, '00000000-0000-4000-8000-000000000002' from public.memberships where invite_email = 'demo.manager1@example.org';
insert into public.assignments (membership_id, shelter_id) select id, '00000000-0000-4000-8000-000000000003' from public.memberships where invite_email = 'demo.manager1@example.org';
insert into public.memberships (org_id, invite_email, display_name, role) values ((select id from public.organizations where legal_name = 'Demo: Emerald Shelter Alliance'), 'demo.manager2@example.org', 'Priya (demo manager)', 'manager');
insert into public.assignments (membership_id, shelter_id) select id, '00000000-0000-4000-8000-000000000001' from public.memberships where invite_email = 'demo.manager2@example.org';
insert into public.assignments (membership_id, shelter_id) select id, '00000000-0000-4000-8000-000000000004' from public.memberships where invite_email = 'demo.manager2@example.org';
insert into public.assignments (membership_id, shelter_id) select id, '00000000-0000-4000-8000-000000000005' from public.memberships where invite_email = 'demo.manager2@example.org';
insert into public.assignments (membership_id, shelter_id) select id, '00000000-0000-4000-8000-000000000006' from public.memberships where invite_email = 'demo.manager2@example.org';
insert into public.assignments (membership_id, shelter_id) select id, '00000000-0000-4000-8000-000000000002' from public.memberships where invite_email = 'demo.manager2@example.org';
insert into public.assignments (membership_id, shelter_id) select id, '00000000-0000-4000-8000-000000000003' from public.memberships where invite_email = 'demo.manager2@example.org';
insert into public.memberships (org_id, invite_email, display_name, role) values ((select id from public.organizations where legal_name = 'Demo: Harbor Faith Network'), 'demo.harbor.admin@example.org', 'Grace (demo admin)', 'admin');
insert into public.memberships (org_id, invite_email, display_name, role) values ((select id from public.organizations where legal_name = 'Demo: Harbor Faith Network'), 'demo.harbor.manager@example.org', 'Luis (demo manager)', 'manager');
insert into public.assignments (membership_id, shelter_id) select id, '00000000-0000-4000-8000-000000000007' from public.memberships where invite_email = 'demo.harbor.manager@example.org';
insert into public.assignments (membership_id, shelter_id) select id, '00000000-0000-4000-8000-000000000008' from public.memberships where invite_email = 'demo.harbor.manager@example.org';
insert into public.memberships (org_id, invite_email, display_name, role) values ((select id from public.organizations where legal_name = 'Demo: Eastside & South County Shelter Services'), 'demo.eastside.admin@example.org', 'Sam (demo admin)', 'admin');
insert into public.memberships (org_id, invite_email, display_name, role) values ((select id from public.organizations where legal_name = 'Demo: Eastside & South County Shelter Services'), 'demo.eastside.manager@example.org', 'Ana (demo manager)', 'manager');
insert into public.assignments (membership_id, shelter_id) select id, '00000000-0000-4000-8000-000000000010' from public.memberships where invite_email = 'demo.eastside.manager@example.org';
insert into public.assignments (membership_id, shelter_id) select id, '00000000-0000-4000-8000-000000000011' from public.memberships where invite_email = 'demo.eastside.manager@example.org';
insert into public.assignments (membership_id, shelter_id) select id, '00000000-0000-4000-8000-000000000012' from public.memberships where invite_email = 'demo.eastside.manager@example.org';
insert into public.reports (shelter_id, reason, note, times) values ('00000000-0000-4000-8000-000000000001', 'full', 'Demo report: they said they were full at 9 PM.', 2);
