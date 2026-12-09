# Migrate — System Design

## 1. Architecture

Migrate uses a static, browser-based frontend with Supabase as its managed backend.

```mermaid
flowchart TD
  U[Student / Landlord / Administrator] --> B[Browser]
  B --> P[HTML pages and CSS]
  P --> J[Vanilla JavaScript modules]
  J --> A[Supabase Auth]
  J --> D[Supabase Postgres + RLS]
  J --> S[Supabase Storage]
  J --> M[Maps module]
  M --> O[OpenStreetMap / Leaflet]
  M --> G[Google Maps optional]
```

### Frontend modules

- `js/config.js`: browser-visible configuration, including the campus reference point.
- `js/lib.js`: shared validation, Kenyan phone normalization, image inspection, distance calculations, filtering and formatting.
- `js/supabaseClient.js`: Supabase client and shared session/error helpers.
- `js/auth.js`: registration and login.
- `js/home.js`, `js/listings.js`, `js/property.js`: public discovery and property details.
- `js/post-house.js`, `js/dashboard.js`: landlord listing workflows.
- `js/admin.js`: moderation and user-role administration.
- `js/cards.js`, `js/favorites.js`: reusable property cards and saved listings.
- `js/map.js`: optional Google Maps integration with Leaflet/OpenStreetMap fallback.

## 2. Data model

The following ERD describes the application-level relationships. Supabase Auth owns the authentication identity; `profiles` stores the corresponding application profile.

```mermaid
erDiagram
  AUTH_USERS ||--|| PROFILES : "has profile"
  AUTH_USERS ||--o{ PROPERTIES : "hosts"
  AUTH_USERS ||--o{ FAVORITES : "saves"
  PROPERTIES ||--o{ PROPERTY_IMAGES : "has photos"
  PROPERTIES ||--o{ FAVORITES : "is saved in"

  AUTH_USERS {
    uuid id PK
    text email
  }
  PROFILES {
    uuid id PK,FK
    text full_name
    text phone
    text university
    text role
    timestamptz created_at
  }
  PROPERTIES {
    uuid id PK
    uuid host_id FK
    text title
    numeric rent
    text property_type
    text area
    text location
    int bedrooms
    text status
    text moderation_status
    text moderation_note
    uuid moderated_by FK
    timestamptz moderated_at
    numeric latitude
    numeric longitude
    timestamptz created_at
    timestamptz updated_at
  }
  PROPERTY_IMAGES {
    uuid id PK
    uuid property_id FK
    text image_url
    text storage_path
    int position
  }
  FAVORITES {
    uuid id PK
    uuid user_id FK
    uuid property_id FK
    timestamptz created_at
  }
```

A unique constraint on `(user_id, property_id)` prevents duplicate favourites. Property images reference their listing. Profile IDs reference Supabase Auth users.

## 3. Authorization model

| Resource | Anonymous | Student | Landlord | Administrator |
|---|---|---|---|---|
| Public approved + available properties | Read | Read | Read | Read |
| Own pending listings | No | No | Read | Read all |
| Create property | No | No | Yes | Yes |
| Update/delete property | No | No | Own only | Yes |
| Read profile | No | Own only | Own only | All |
| Update profile | No | Own permitted fields | Own permitted fields | Admin-managed |
| Manage favourites | No | Own only | No | Not part of normal workflow |
| Upload listing photos | No | No | Own listing folder | Admin-managed |
| Approve/flag/reject | No | No | No | Yes |

The table is a design summary. Actual access is enforced by Postgres RLS, database triggers and Supabase Storage policies. Hiding a navigation link is not an authorization control.

## 4. Listing lifecycle

```mermaid
stateDiagram-v2
  [*] --> Pending: landlord creates listing
  Pending --> Approved: administrator approves
  Pending --> Rejected: administrator rejects
  Pending --> Flagged: administrator flags
  Approved --> Pending: landlord edits details/photos
  Flagged --> Pending: landlord edits details/photos
  Rejected --> Pending: landlord edits details/photos
  Approved --> Taken: landlord marks unavailable
  Taken --> Approved: landlord marks available
```

Availability (Available/Taken) is independent of moderation (Pending/Approved/Flagged/Rejected). Public discovery requires both Approved and Available.

## 5. Security considerations

- The browser uses only the Supabase publishable key. A service-role key must never be committed or shipped to the browser.
- RLS must remain enabled on profiles, properties, property_images and favorites.
- Signup metadata cannot grant administrator status.
- Listing owners cannot modify host ownership or moderation fields through the public API.
- Material listing edits and photo changes re-enter moderation.
- The current image bucket is public-read because property photographs are intended for public listings. Do not store identity documents, private correspondence or payment records in it.
- Admin status must be granted through a trusted database operation and protected operator access.

## 6. Known boundaries

The system does not independently verify landlords, guarantee property accuracy, process payments, provide tenancy agreements, or calculate road distance. These are explicit scope boundaries, not implemented capabilities.
