# Software Requirements Specification (SRS)

## 1. Purpose

Migrate is a campus-focused accommodation listing platform for students of Presbyterian University of East Africa (PUEA). It helps students discover rental accommodation in Thogoto and Kikuyu and gives landlords and agents a controlled way to publish available properties.

## 2. Scope

The first release supports account registration and login, property discovery, filtering, property details, landlord listing management, administrator moderation, favourites, photo storage and direct landlord contact.

The first release does **not** process rent payments, create tenancy agreements, provide in-app messaging, guarantee landlord identity, or independently certify property condition.

## 3. User classes

- **Student:** searches approved, available properties; views details and contact information; saves and removes favourites.
- **Landlord/agent:** creates listings, uploads photos, edits own listings, changes availability and deletes own listings.
- **Administrator:** reviews listings, approves/flags/rejects or removes them, and manages student/landlord account roles. Administrator privileges are granted through a trusted database operation, not public registration.

## 4. Functional requirements

| ID | Requirement |
|---|---|
| FR-01 | The system shall allow a user to register with a name, email, Kenyan phone number, role and password. |
| FR-02 | The system shall authenticate users through Supabase Auth. |
| FR-03 | The system shall restrict self-selected signup roles to student or landlord. |
| FR-04 | Students shall browse only approved and available properties. |
| FR-05 | Students shall search and filter properties by keyword, area, type, rent, bedrooms and distance where coordinates exist. |
| FR-06 | Students shall view property photos, rent, description, amenities, location and landlord contact options. |
| FR-07 | Students shall add and remove favourites, with favourites persisted per account. |
| FR-08 | Landlords shall create a listing with validated details and at least one valid photo. |
| FR-09 | New landlord listings shall enter pending moderation and shall not appear in public results until approved. |
| FR-10 | Landlords shall edit and delete only their own listings. Material edits and photo changes shall return the listing to pending moderation. |
| FR-11 | Landlords shall change availability between Available and Taken without changing moderation status. |
| FR-12 | Administrators shall review listings and record moderation status and notes. |
| FR-13 | Administrators shall manage student/landlord roles; only a trusted database administrator may grant the admin role. |
| FR-14 | The system shall enforce authorization at the database and storage layers, not only through hidden interface controls. |
| FR-15 | The system shall show useful loading, empty, validation and failure states. |

## 5. Non-functional requirements

- **Security:** enable Row Level Security on user data; enforce ownership and role rules server-side; never expose the Supabase service-role key.
- **Privacy:** expose only information needed for the rental workflow. Profile records are not public.
- **Usability:** support mobile and desktop browsers, clear labels, keyboard navigation and understandable error messages.
- **Reliability:** failed requests must not be presented as successful operations; retry paths should be available where appropriate.
- **Performance:** load listing images lazily and limit/paginate result sets.
- **Maintainability:** keep shared validation and formatting in reusable modules; version database changes as migrations.
- **Accessibility:** use semantic HTML, visible focus, labels, skip links and accessible status announcements.

## 6. Business rules

1. Public listings must be both approved and Available.
2. A listing's moderation state and availability state are independent.
3. A landlord cannot approve, flag or reject their own listing.
4. A student cannot create listings or manage landlord data.
5. A landlord cannot read or change another landlord's private/pending listing.
6. Favourites belong to one student and a student cannot create a favourite for another user.
7. Listing photos are public listing media in the current implementation; they must not contain private identity or payment documents.
8. Moderation is a content review, not proof that a landlord or property has been independently verified.

## 7. Assumptions and constraints

- Users have internet access and a modern browser.
- Supabase Auth, Postgres and Storage are available.
- Google Maps is optional; OpenStreetMap/Leaflet is the fallback.
- Campus coordinates are approximate and should be verified against the campus gate.
- Property distance is straight-line Haversine distance, not road travel distance.

## 8. Acceptance criteria

The system is ready for academic demonstration when each critical user journey in the test plan passes, unauthorized database operations are denied, public listings exclude pending/flagged/rejected/taken properties, and the project documentation accurately reflects the deployed configuration.
