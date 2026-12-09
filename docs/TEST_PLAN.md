# Migrate — Test Plan

## 1. Test strategy

Run three layers of tests:

1. **Unit tests:** shared pure functions in `tests/lib.test.js` (validation, phone normalization, image signature checks, distance, filtering, sorting and escaping).
2. **Page-level tests:** real page scripts in jsdom with an in-memory fake Supabase implementation in `tests/pages.test.js`. These test DOM wiring and expected client behaviour; they do not prove real network, browser rendering or hosted database behavior.
3. **Database tests:** `tests/db/run.sh` applies migrations twice to a throwaway Postgres database and runs RLS, role, constraint and storage checks.

GitHub Actions runs the Node and database suites. A successful CI run is evidence for those test environments only, not proof of live Supabase configuration.

## 2. Core functional test cases

| ID | Role | Test | Expected result | Evidence to record |
|---|---|---|---|---|
| F-01 | Visitor | Open home page with listings | Only approved and available listings appear | Screenshot |
| F-02 | Visitor | Search Thogoto and filter by type/rent | Matching listings and result count are shown | Search URL + screenshot |
| F-03 | Visitor | Open property details | Photos, rent, description, map/distance and contact actions appear | Screenshot |
| F-04 | Student | Register with valid details | Auth user and profile are created | Auth + profile record |
| F-05 | Student | Register with invalid email/phone/password | Submission is blocked with field-level errors | Screenshot |
| F-06 | Student | Login with incorrect password | Access is denied with a safe error message | Screenshot |
| F-07 | Student | Save and remove a favourite | Favourite persists and can be removed | Database row |
| F-08 | Student | Attempt to open landlord posting workflow | Posting is denied | Screenshot + RLS result |
| F-09 | Landlord | Create listing with valid details and photos | Listing is created as Pending and is not public | Dashboard + database row |
| F-10 | Landlord | Upload a non-image or oversized file | File is rejected | Validation message |
| F-11 | Landlord | Edit a listing's rent/details | Listing returns to Pending | Database row |
| F-12 | Landlord | Add/remove listing photos | Listing returns to Pending | Database row |
| F-13 | Landlord | Mark listing Taken / Available | Availability changes; moderation state does not | Database row |
| F-14 | Landlord | Modify another landlord's listing | Database denies the operation | RLS test |
| F-15 | Administrator | Approve a pending listing | Listing becomes public only if Available | Public listings query |
| F-16 | Administrator | Reject or flag a listing | Listing remains hidden; note is stored | Admin page + database row |
| F-17 | Visitor | Request pending/flagged/rejected listing | Listing is not returned publicly | Query result |
| F-18 | User | Delete a listing with photos | Listing and image metadata are removed; storage cleanup is checked | Database + Storage |
| F-19 | Student | Attempt to change own role to landlord/admin | Database prevents self-promotion | RLS/trigger test |
| F-20 | Visitor | Load the web app manifest | Valid JSON and icon path are returned | Browser network panel |

## 3. Security test matrix

| ID | Attack / misuse | Expected enforcement |
|---|---|---|
| S-01 | Student inserts a property row | RLS rejects it |
| S-02 | Landlord changes `host_id` | Trigger/RLS prevent reassignment |
| S-03 | Landlord sets moderation status to Approved | Trigger forces/retains Pending |
| S-04 | Landlord edits a reviewed listing | Trigger returns it to Pending |
| S-05 | Landlord changes another user's property | RLS returns no affected row / denies operation |
| S-06 | User updates own profile role to admin | Role guard prevents it |
| S-07 | Signup supplies `role=admin` metadata | Signup trigger assigns a non-admin role |
| S-08 | User reads another user's favourites/profile | RLS denies access |
| S-09 | User uploads into another user's storage folder | Storage policy denies upload |
| S-10 | Anonymous user uploads an image | Storage policy denies upload |

## 4. Manual end-to-end verification

Before final submission, test with separate real accounts for student, landlord and administrator against the configured Supabase project. Use test listings and test images; do not use real payment or identity documents.

Record:
- Browser and device used.
- Date and tester role.
- Steps performed.
- Expected and actual result.
- Pass/fail status.
- Screenshot or database evidence.
- Defect found and corrective action.

## 5. User evaluation

Conduct a small usability study with approximately 10–15 PUEA students and a few landlords/agents, subject to consent and availability. Ask participants to find a bedsitter under a chosen budget, search an area, inspect a listing, save a favourite, create an account, or submit a listing. Observe task completion and confusion points; summarize feedback and resulting changes. Do not claim that this study has been completed until participants have actually tested the system.

## 6. Execution status

Test definitions are not test results. Populate an execution record only after running each suite and the live manual checks. Never report a simulated jsdom result as a successful real-browser or hosted-Supabase test.
