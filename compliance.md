# GDPR Data Deletion API — Compliance Documentation

## 1. Purpose and Scope

This document defines the compliance requirements, data handling procedures, and operational controls for the GDPR Data Deletion API. It applies to all systems, services, and personnel involved in processing personal data subject to the General Data Protection Regulation (EU) 2016/679.

The API enables data subjects to exercise their right to erasure (Article 17) and right to restriction of processing (Article 18) in a verifiable, auditable, and timely manner.

---

## 2. Legal Basis

| GDPR Article | Right | API Support |
|---|---|---|
| Article 15 | Right of access | Out of scope (see Access API) |
| Article 16 | Right to rectification | Out of scope (see Rectification API) |
| Article 17 | Right to erasure | **In scope** |
| Article 18 | Right to restriction of processing | **In scope** |
| Article 20 | Right to data portability | Out of scope (see Portability API) |
| Article 21 | Right to object | Out of scope (see Objection API) |
| Article 22 | Automated decision-making | Out of scope |

The deletion API is the primary mechanism for fulfilling Article 17 requests. Restriction requests (Article 18) are handled through the same endpoint with a distinct operation type.

---

## 3. Data Subject Identification and Verification

### 3.1 Identity Verification Requirements

Before any deletion or restriction action is executed, the system must verify the identity of the requester. The verification process must meet the following criteria:

- **Authentication**: The requester must present valid credentials (OAuth 2.0 bearer token, API key, or signed JWT) that are cryptographically bound to the data subject's identity.
- **Identity Proof**: For high-sensitivity deletion requests (e.g., deletion of all personal data across all services), the system must require additional identity proof such as:
  - Government-issued ID verification
  - Two-factor authentication (2FA) confirmation
  - Signed legal request with notarization
- **Delegated Requests**: Where a third party (e.g., legal representative, DPO) submits a request on behalf of a data subject, the system must verify:
  - A valid power of attorney or legal mandate
  - The identity of the representative
  - The scope of the delegation

### 3.2 Pseudonymization and Anonymization

- **Pseudonymized data** remains personal data under GDPR and must be subject to deletion requests.
- **Anonymized data** (irreversibly stripped of all identifiers) is outside the scope of GDPR and does not require deletion.
- The system must maintain a clear distinction between pseudonymized and anonymized records and apply deletion only to pseudonymized records.

---

## 4. API Specification

### 4.1 Endpoint

```
POST /api/v1/gdpr/deletion
```

### 4.2 Request Headers

| Header | Required | Description |
|---|---|---|
| `Authorization` | Yes | Bearer token for authentication |
| `Content-Type` | Yes | `application/json` |
| `X-Request-Id` | Yes | Unique UUID for request tracking and audit |
| `X-Client-IP` | No | Client IP address for logging (if not available from connection) |
| `X-Data-Subject-Id` | Yes | Internal unique identifier of the data subject |

### 4.3 Request Body

```json
{
  "operation": "delete",
  "scope": "all",
  "data_categories": [],
  "reason": "Withdrawal of consent",
  "legal_basis": "Article 17(1)(a)",
  "effective_date": "2025-01-15T00:00:00Z",
  "callback_url": "https://example.com/gdpr-callback",
  "metadata": {
    "request_reference": "GDPR-2025-001234",
    "representative_name": null,
    "representative_email": null
  }
}
```

#### Field Descriptions

| Field | Type | Required | Description |
|---|---|---|---|
| `operation` | string | Yes | One of: `delete`, `restrict`, `unrestrict` |
| `scope` | string | Yes | One of: `all`, `specific` |
| `data_categories` | array of strings | Conditional | Required when `scope` is `specific`. List of data categories to delete (e.g., `["email", "phone", "location_history"]`) |
| `reason` | string | Yes | Human-readable reason for the request |
| `legal_basis` | string | Yes | Specific GDPR article and paragraph cited |
| `effective_date` | string (ISO 8601) | No | Date when deletion should take effect. Defaults to immediate |
| `callback_url` | string (URL) | No | URL to receive a callback when the operation completes |
| `metadata` | object | No | Additional metadata for tracking |
| `metadata.request_reference` | string | No | Internal reference number |
| `metadata.representative_name` | string | No | Name of the representative (if delegated) |
| `metadata.representative_email` | string | No | Email of the representative (if delegated) |

### 4.4 Response

#### 202 Accepted

```json
{
  "request_id": "550e8400-e29b-41d4-a716-446655440000",
  "status": "accepted",
  "data_subject_id": "ds-12345",
  "operation": "delete",
  "scope": "all",
  "estimated_completion": "2025-01-15T02:00:00Z",
  "created_at": "2025-01-15T00:00:00Z",
  "status_url": "/api/v1/gdpr/deletion/550e8400-e29b-41d4-a716-446655440000"
}
```

#### 200 OK (Status Check)

```json
{
  "request_id": "550e8400-e29b-41d4-a716-446655440000",
  "status": "completed",
  "data_subject_id": "ds-12345",
  "operation": "delete",
  "scope": "all",
  "completed_at": "2025-01-15T01:30:00Z",
  "deleted_records": 1542,
  "deleted_categories": ["email", "phone", "location_history", "profile", "transactions"],
  "retained_records": 0,
  "retained_reasons": [],
  "audit_log_id": "audit-98765"
}
```

#### 400 Bad Request

```json
{
  "error": "invalid_request",
  "message": "Field 'data_categories' is required when scope is 'specific'",
  "details": {
    "field": "data_categories"
  }
}
```

#### 401 Unauthorized

```json
{
  "error": "unauthorized",
  "message": "Invalid or expired authentication token"
}
```

#### 403 Forbidden

```json
{
  "error": "forbidden",
  "message": "Identity verification failed. Additional proof required for this operation",
  "required_verification": ["government_id", "2fa"]
}
```

#### 404 Not Found

```json
{
  "error": "not_found",
  "message": "Data subject with ID 'ds-99999' not found"
}
```

#### 409 Conflict

```json
{
  "error": "conflict",
  "message": "A deletion request for this data subject is already in progress",
  "existing_request_id": "550e8400-e29b-41d4-a716-446655440001"
}
```

#### 422 Unprocessable Entity

```json
{
  "error": "unprocessable",
  "message": "Legal basis 'Article 17(1)(z)' is not recognized",
  "valid_legal_bases": [
    "Article 17(1)(a)",
    "Article 17(1)(b)",
    "Article 1