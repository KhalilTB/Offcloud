# Offcloud API Documentation

Access Offcloud programmatically with the RESTful API.

## Table of Contents

- [Introduction](#introduction)
- [Base URL](#base-url)
- [Authentication](#authentication)
- [OAuth Device Authorization Flow](#oauth-device-authorization-flow)
- [Main API Endpoints](#main-api-endpoints)
  - [`GET /api/account/info`](#get-apiaccountinfo)
  - [`GET /api/sites`](#get-apisites)
  - [`POST /api/cache/info`](#post-apicacheinfo)
  - [`POST /api/cache/download`](#post-apicachedownload)
  - [`POST /api/cloud`](#post-apicloud)
  - [`POST /api/cloud/status`](#post-apicloudstatus)
  - [`GET /api/cloud/explore/{requestId}`](#get-apicloudexplorerequestid)
  - [`GET /api/cloud/history`](#get-apicloudhistory)
  - [`POST /api/cloud/remove`](#post-apicloudremove)
- [Legacy API Endpoints](#legacy-api-endpoints)
  - [`POST /api/instant`](#post-apiinstant-legacy)
  - [`GET /api/cloud/remove/{requestId}`](#get-apicloudremoverequestid-legacy)
  - [`POST /api/cache`](#post-apicache-legacy)
- [Error Responses](#error-responses)
  - [HTTP Status Codes](#http-status-codes)
  - [Error Codes](#error-codes-new)
  - [Download Failure Codes](#download-failure-codes-new)
- [Additional Notes](#additional-notes)

---

## Introduction

> **Compatibility Notice:**
> As much of the original Offcloud API as possible has been migrated so existing applications and integrations continue to function without modification. Where older variants still saw significant use, redundant implementations were kept and marked as **legacy**.
>
> For an endpoint-by-endpoint mapping of changes from the original API, see the [API Migration Guide](https://offcloud.com/api/migration).

The Offcloud API allows developers to:

- Retrieve account information and premium status
- Check if torrents are cached, available for instant download, and inspect filenames inside them
- Obtain direct download links for cached torrent files
- Queue, monitor, explore, list, and remove cloud downloads

---

## Base URL

```text
https://offcloud.com/api
```

All API requests (except OAuth endpoints under `https://offcloud.com/oauth/...`) should be made to this base URL.

---

## Authentication

All API requests require authentication using your API key.

### Obtaining Your API Key

- Find your API key in [Account → API Key](https://offcloud.com/account).
- Alternatively, obtain an API key programmatically using the [OAuth Device Authorization Flow](#oauth-device-authorization-flow) (useful for smart TVs, set-top boxes, and other input-constrained devices).

> **Security Note:** Keep your API key secure and do not share it publicly. If compromised, generate a new one from your account settings.

### Bearer Token Authentication (Recommended)

Pass your API key in the `Authorization` header as a Bearer token:

```http
Authorization: Bearer YOUR_API_KEY
```

**Example Request:**

```bash
curl -X POST "https://offcloud.com/api/cloud" \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"url":"https://example.com/file.zip"}'
```

### Query Parameter Authentication (Legacy)

For backwards compatibility, you can pass the API key as a query parameter using either `key` or `apiKey` (the original API's parameter name). Both are legacy and may be removed in the future.

```text
https://offcloud.com/api/*?key=YOUR_API_KEY
https://offcloud.com/api/*?apiKey=YOUR_API_KEY
```

**Example Request (Legacy):**

```bash
curl -X POST "https://offcloud.com/api/cloud?key=YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"url":"https://example.com/file.zip"}'
```

---

## OAuth Device Authorization Flow

For devices without easy text input (smart TVs, set-top boxes, etc.), use the OAuth 2.0 Device Authorization Grant flow (RFC 8628) so users can authorize the device in a browser on another device.

### Flow Overview

1. **Request device code:** Call `POST /oauth/device/code`
2. **Display code to user:** Show `user_code` and `verification_uri`
3. **User authorizes:** User visits the URL on their phone/computer and enters the code
4. **Poll for token:** Poll `POST /oauth/token` until authorization completes

### Step 1: Request Device Code

`POST https://offcloud.com/oauth/device/code`

No parameters are required. (`client_id` and `scope` are optional and not validated.)

**Request:**

```bash
curl -X POST "https://offcloud.com/oauth/device/code" \
  -H "Content-Type: application/json" \
  -d '{}'
```

**Response:**

```json
{
  "device_code": "dc_abc123...",
  "user_code": "ABCD-EFGH",
  "verification_uri": "https://offcloud.com/activate",
  "verification_uri_complete": "https://offcloud.com/activate?code=ABCD-EFGH",
  "expires_in": 600,
  "interval": 5
}
```

| Field | Description |
| --- | --- |
| `device_code` | Used to poll for the access token (keep secret) |
| `user_code` | Code displayed to the user (format: `XXXX-XXXX`) |
| `verification_uri` | URL where the user authorizes the device |
| `verification_uri_complete` | Same URL with the code pre-filled (ideal for QR codes) |
| `expires_in` | Expiration time in seconds (`600` = 10 minutes) |
| `interval` | Polling interval in seconds (`5`) |

### Step 2: Poll for Access Token

`POST https://offcloud.com/oauth/token`

Poll this endpoint every `interval` seconds (5s) until you receive an access token or terminal error.

**Request Body:**

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `grant_type` | string | Yes | Must be `"urn:ietf:params:oauth:grant-type:device_code"` |
| `device_code` | string | Yes | The `device_code` returned from Step 1 |

**Request:**

```bash
curl -X POST "https://offcloud.com/oauth/token" \
  -H "Content-Type: application/json" \
  -d '{
    "grant_type": "urn:ietf:params:oauth:grant-type:device_code",
    "device_code": "dc_abc123..."
  }'
```

**Success Response:**

```json
{
  "access_token": "your_api_key_here",
  "token_type": "Bearer",
  "expires_in": 2592000
}
```

The `access_token` is the user's API key. Pass it in the `Authorization: Bearer` header for all subsequent API requests.

**OAuth Error Responses:**

| Error | Description | Action |
| --- | --- | --- |
| `authorization_pending` | User hasn't authorized yet | Continue polling |
| `slow_down` | Polling too fast | Increase polling interval by 5 seconds |
| `expired_token` | Code expired (10 minutes passed) | Restart from Step 1 |
| `access_denied` | User denied authorization | Stop polling and inform user |

**Example Error Response:**

```json
{
  "error": "authorization_pending",
  "error_description": "The user has not yet authorized the device"
}
```

> **Implementation Tips:**
> - Display `user_code` prominently on screen.
> - Show `verification_uri` or generate a QR code from `verification_uri_complete`.
> - Start polling immediately after displaying the code, respecting `interval` (5 seconds).
> - Handle `authorization_pending` silently and keep polling.
> - Store `access_token` securely once received.

---

## Main API Endpoints

### Quick Reference

| Method | Endpoint | Description |
| --- | --- | --- |
| `GET` | [`/api/account/info`](#get-apiaccountinfo) | Account details & premium status |
| `GET` | [`/api/sites`](#get-apisites) | List supported video sites |
| `POST` | [`/api/cache/info`](#post-apicacheinfo) | Check cache status for multiple URLs |
| `POST` | [`/api/cache/download`](#post-apicachedownload) | Get download URLs for a cached URL |
| `POST` | [`/api/cloud`](#post-apicloud) | Queue a URL, magnet, or `.torrent`/`.nzb` file for cloud download |
| `POST` | [`/api/cloud/status`](#post-apicloudstatus) | Check a cloud download's status |
| `GET` | [`/api/cloud/explore/{requestId}`](#get-apicloudexplorerequestid) | List file URLs (or detailed metadata) in a cloud transfer |
| `GET` | [`/api/cloud/history`](#get-apicloudhistory) | List current active cloud transfers |
| `POST` | [`/api/cloud/remove`](#post-apicloudremove) | Remove one or more cloud downloads |

---

### `GET /api/account/info`

Get account information for the authenticated user, including premium status and download availability.

**Example Request:**

```bash
curl "https://offcloud.com/api/account/info" \
  -H "Authorization: Bearer YOUR_API_KEY"
```

**Example Response:**

```json
{
  "user_id": "a7f3c9e2",
  "email": "user@example.com",
  "is_premium": true,
  "expiration_date": "2026-12-31",
  "can_download": true
}
```

**Response Fields:**

| Field | Description |
| --- | --- |
| `user_id` | User ID as an alphanumeric string |
| `email` | The account's email address |
| `is_premium` | Whether the user has an active premium subscription |
| `expiration_date` | Premium expiration date in `YYYY-MM-DD` format (`null` if not premium) |
| `can_download` | Whether the user can currently download files |

---

### `GET /api/sites`

List the video sites Offcloud supports, along with their current status. Only sites that can be added to the cloud are returned.

**Example Request:**

```bash
curl "https://offcloud.com/api/sites" \
  -H "Authorization: Bearer YOUR_API_KEY"
```

**Example Response:**

```json
[
  {
    "name": "examplesite1.com",
    "status": "up",
    "aliases": ["examplesite1.com"]
  },
  {
    "name": "examplesite2.com",
    "status": "down",
    "aliases": ["examplesite2.com"]
  }
]
```

**Response Fields:**

| Field | Description |
| --- | --- |
| `name` | Site identifier (e.g. `examplesite1.com`) |
| `status` | Either `up` or `down` |
| `aliases` | Every domain this site can be reached on, including the primary `name`. Match a URL's domain against this list to determine if Offcloud supports it. |

> **Note:** This list covers supported video sites. Torrents/magnets and direct HTTP, HTTPS, and FTP links also work, but are not listed individually.

---

### `POST /api/cache/info`

Check cache status for multiple URLs and optionally retrieve file metadata (without download URLs), including folder structure and filenames.

**Request Body:**

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `urls` | array | Yes | Array of magnet links to check (other URL types currently return `cached: false`) |
| `includeFiles` | boolean | No | Whether to include file details (default: `false`) |

**Example Request (without files):**

```bash
curl -X POST "https://offcloud.com/api/cache/info" \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"urls":["magnet:?xt=urn:btih:...","magnet:?xt=urn:btih:..."]}'
```

**Example Response (without files):**

```json
[
  {
    "cached": true
  },
  {
    "cached": false
  }
]
```

**Example Request (with files):**

```bash
curl -X POST "https://offcloud.com/api/cache/info" \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"urls":["magnet:?xt=urn:btih:...","magnet:?xt=urn:btih:..."],"includeFiles":true}'
```

**Example Response (with files):**

```json
[
  {
    "cached": true,
    "files": [
      {
        "folder": [],
        "filename": "readme.txt",
        "size": 5000
      },
      {
        "folder": ["Season 1"],
        "filename": "video.mkv",
        "size": 1024000000
      },
      {
        "folder": ["Season 1", "Subtitles"],
        "filename": "subtitle.srt",
        "size": 8000
      }
    ]
  },
  {
    "cached": false,
    "files": []
  }
]
```

> **Note:** By default, only `cached` is returned. Set `includeFiles: true` to receive the `files` array containing `folder` (array of folder names), `filename`, and `size` (in bytes). For non-cached torrents, `files` is empty (`[]`). Response order matches the input `urls` array order.

---

### `POST /api/cache/download`

Get direct download URLs and file metadata for files in a cached torrent.

**Request Body:**

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `url` | string | Yes | Magnet link or torrent URL |

**Example Request:**

```bash
curl -X POST "https://offcloud.com/api/cache/download" \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"url":"magnet:?xt=urn:btih:..."}'
```

**Example Response:**

```json
[
  {
    "folder": [],
    "filename": "readme.txt",
    "size": 5000,
    "url": "https://cdn.offcloud.com/download/..."
  },
  {
    "folder": ["Season 1"],
    "filename": "video.mkv",
    "size": 1024000000,
    "url": "https://cdn.offcloud.com/download/..."
  },
  {
    "folder": ["Season 1", "Subtitles"],
    "filename": "subtitle.srt",
    "size": 8000,
    "url": "https://cdn.offcloud.com/download/..."
  }
]
```

**Response Fields:**

| Field | Tag | Description |
| --- | --- | --- |
| `folder` | | Array of folder names representing the file's path within the torrent (`[]` for root-level files) |
| `filename` | | Name of the file |
| `size` | `NEW` | File size in bytes |
| `url` | | Direct download URL for the file |

> **Note:** Use `/api/cache/info` if you only need to check cache status without generating download URLs.

---

### `POST /api/cloud`

Add a download to your cloud. Accepts every supported source as a URL (magnet, torrent URL, NZB, HTTP, HTTPS, FTP) or as an uploaded `.torrent` / `.nzb` file.

**Request Body:**

Provide **exactly one** source: either `url` or `file`.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `url` | string | One source | URL of the resource to download (magnet, torrent URL, NZB, HTTP, HTTPS, or FTP link) |
| `file` | file | One source | A `.torrent` / `.nzb` file sent as a `multipart/form-data` upload |

**Example Request (URL):**

```bash
curl -X POST "https://offcloud.com/api/cloud" \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"url":"magnet:?xt=urn:btih:..."}'
```

**Example Request (File Upload):**

```bash
curl -X POST "https://offcloud.com/api/cloud" \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -F "file=@my.torrent"
```

**Example Response:**

```json
{
  "requestId": "abc123",
  "fileName": "Movie.mkv",
  "status": "created",
  "originalLink": "magnet:?xt=..."
}
```

**Response Fields:**

| Field | Tag | Description |
| --- | --- | --- |
| `requestId` | | The download's request ID — use it with the status, explore, and remove endpoints |
| `fileName` | | Detected name of the download |
| `status` | | Current status: `created` (queued/in progress), `downloaded` (finished, files ready), or `error` (failed) |
| `originalLink` | `LEGACY` | Echoes the submitted URL. Redundant — do not rely on this field. |

> **Important:** Poll `/api/cloud/status` until status becomes `"downloaded"`, then call `/api/cloud/explore/{requestId}` to get file URLs.

#### Folder and Container Links

A folder link (e.g. `mega.nz/folder/...`) or a `.dlc` / `.ccf` / `.rsdf` container is not added as a single download. The request returns **HTTP 400** with the extracted links in `links`; submit them individually:

```json
{
  "error": "This link is a folder or container and was not added. Add the links it contains individually.",
  "links": [
    "https://mega.nz/...",
    "https://mega.nz/..."
  ]
}
```

---

### `POST /api/cloud/status`

Check the status of a cloud download.

**Request Body:**

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `requestId` | string | Yes | The request ID from the cloud download |

**Example Request:**

```bash
curl -X POST "https://offcloud.com/api/cloud/status" \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"requestId":"abc123"}'
```

**Example Response:**

```json
{
  "status": {
    "status": "created",
    "requestId": "abc123",
    "fileName": "Movie.mkv",
    "progress": 0.42,
    "message": "Downloading...",
    "errorCode": null,
    "createdOn": "2026-06-10T15:35:30.021Z"
  }
}
```

> **Note:** The result is nested inside a `status` object for compatibility with legacy applications built against the original Offcloud API. Read the download state from `status.status`.

**Response Fields (inside `status`):**

| Field | Tag | Description |
| --- | --- | --- |
| `requestId` | | The download's request ID |
| `fileName` | | Detected name of the download |
| `status` | | Current status (see values below) |
| `progress` | `NEW` | Download progress as a float between `0.0` and `1.0` (`null` when finished or errored) |
| `message` | `NEW` | Human-readable status message from the backend (e.g. `"Downloading..."`, `"Seeding..."`). May be `null`. For failed downloads, contains the failure reason text. |
| `errorCode` | `NEW` | Machine-readable failure reason — see [Download Failure Codes](#download-failure-codes-new). `null` unless status is `error`. |
| `createdOn` | `NEW` | Creation timestamp (ISO 8601, UTC). Matches `/api/cloud/history`. |

**Status Values:**

| Status | Meaning |
| --- | --- |
| `created` | The download has been accepted and is queued or in progress |
| `downloaded` | The download has finished and files are ready to retrieve |
| `error` | The download failed; inspect `errorCode` for the reason |

---

### `GET /api/cloud/explore/{requestId}`

Explore the files inside a multi-file download. Returns a flat array of download URLs by default (`simple` format), or file metadata including size and folder path with `format=detailed`.

**Query Parameters:**

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `format` | string | No | `"simple"` for URL array (default), `"detailed"` for file metadata |

**Example Request:**

```bash
curl "https://offcloud.com/api/cloud/explore/abc123" \
  -H "Authorization: Bearer YOUR_API_KEY"
```

**Example Response (Simple Format — default):**

```json
[
  "https://de-12.offcloud.com/cloud/download/abc123/1/video.mkv",
  "https://de-12.offcloud.com/cloud/download/abc123/2/subtitle.srt"
]
```

> **Note:** The `simple` format returns only download URLs without file metadata (`size`) or directory/path information. Use `?format=detailed` if you need per-file metadata or folder structure.

**Example Response (Detailed Format — `?format=detailed`):**

```json
{
  "files": [
    {
      "id": "1",
      "name": "video.mkv",
      "size": 1024000000,
      "path": "My Show/video.mkv",
      "url": "https://de-12.offcloud.com/cloud/download/abc123/1/video.mkv"
    },
    {
      "id": "2",
      "name": "episode1.mkv",
      "size": 734003200,
      "path": "My Show/Season 1/episode1.mkv",
      "url": "https://de-12.offcloud.com/cloud/download/abc123/2/episode1.mkv"
    }
  ]
}
```

**Detailed Format Fields:**

| Field | Tag | Description |
| --- | --- | --- |
| `id` | `LEGACY` | 1-based position within this response (not a persistent file identifier). Do not rely on this field. |
| `name` | `LEGACY` | Defunct — the filename is already the last segment of `path`. Do not rely on this field. |
| `size` | `NEW` | File size in bytes |
| `path` | | Full path of the file within the download, including subfolders (slash-delimited, no leading slash) |
| `url` | | Direct download URL for the file |

> **Subfolders:** Directory structure is represented in `path` (e.g. `My Show/Season 1/episode1.mkv`). The download `url` is a flat per-file link and does **not** encode the folder path — always use `path` to reconstruct the directory tree.

> **Single-File Torrents:** For single-file downloads, this endpoint returns HTTP 400 with `{"error": "Bad archive"}` (`code: "single_file"`). Single-file downloads do not need file exploration.

---

### `GET /api/cloud/history`

List your current active cloud transfers.

> **Note:** This returns your active cloud transfers (the same list shown on the Cloud Transfers page, from which items can be deleted via `/api/cloud/remove`). It is **not** the website's History page, which is a separate, complete download history.

**Example Request:**

```bash
curl "https://offcloud.com/api/cloud/history" \
  -H "Authorization: Bearer YOUR_API_KEY"
```

**Example Response:**

```json
[
  {
    "requestId": "abc123",
    "fileName": "Movie.mkv",
    "status": "created",
    "progress": 0.42,
    "message": "Downloading...",
    "errorCode": null,
    "originalLink": "magnet:?xt=...",
    "createdOn": "2026-06-10T15:35:30.021Z"
  }
]
```

**Response Fields:**

| Field | Tag | Description |
| --- | --- | --- |
| `requestId` | | The download's request ID |
| `fileName` | | Detected name of the download |
| `status` | | Current status: `created`, `downloaded`, or `error` (same as `/api/cloud/status`) |
| `progress` | `NEW` | Download progress as a float between `0.0` and `1.0` (`null` when finished or errored) |
| `message` | `NEW` | Human-readable status message (e.g. `"Downloading..."`, `"Seeding..."`). May be `null`. Failure reason text on error. |
| `errorCode` | `NEW` | Machine-readable failure reason — see [Download Failure Codes](#download-failure-codes-new). `null` unless status is `error`. |
| `originalLink` | `LEGACY` | Transfer source as stored by the backend — for magnet submissions this is an internal `<infohash>.torrent` filename, **not** the link submitted. Do not rely on this field. |
| `createdOn` | | Creation timestamp (ISO 8601, UTC) |

---

### `POST /api/cloud/remove`

Remove one or more cloud downloads in a single request.

**Request Body:**

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `requests` | array | Yes | Array of request IDs to remove |

**Example Request:**

```bash
curl -X POST "https://offcloud.com/api/cloud/remove" \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"requests":["abc123","def456","ghi789"]}'
```

**Example Response:**

```json
{
  "success": true
}
```

---

## Legacy API Endpoints

> **Warning:** Legacy endpoints are kept for backwards compatibility and may be removed in a future release. Each is fully covered by a main endpoint above — prefer the replacement for new integrations.

| Method | Legacy Endpoint | Recommended Replacement |
| --- | --- | --- |
| `POST` | [`/api/instant`](#post-apiinstant-legacy) | `POST /api/cloud` |
| `GET` | [`/api/cloud/remove/{requestId}`](#get-apicloudremoverequestid-legacy) | `POST /api/cloud/remove` |
| `POST` | [`/api/cache`](#post-apicache-legacy) | `POST /api/cache/info` |

---

### `POST /api/instant` `[LEGACY]`

> **Legacy:** Use `POST /api/cloud` instead — it makes the identical request and determines the download type automatically from the URL.

Create a download from an HTTP, HTTPS, FTP, or magnet link. Behaves identically to `/api/cloud`; poll `/api/cloud/status` for completion.

**Request Body:**

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `url` | string | Yes | HTTP, HTTPS, FTP, or magnet link |

**Example Request:**

```bash
curl -X POST "https://offcloud.com/api/instant" \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"url":"https://example.com/file.zip"}'
```

**Example Response:**

```json
{
  "requestId": "abc123",
  "fileName": "file.zip",
  "status": "created",
  "originalLink": "https://example.com/file.zip"
}
```

---

### `GET /api/cloud/remove/{requestId}` `[LEGACY]`

> **Legacy:** Use `POST /api/cloud/remove` with `{"requests":["<requestId>"]}` instead.

Remove a single cloud download by its request ID.

**URL Parameters:**

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `requestId` | string | Yes | The request ID of the cloud download to remove |

**Example Request:**

```bash
curl "https://offcloud.com/api/cloud/remove/abc123" \
  -H "Authorization: Bearer YOUR_API_KEY"
```

**Example Response:**

```json
{
  "success": true
}
```

---

### `POST /api/cache` `[LEGACY]`

> **Legacy:** Use `POST /api/cache/info` instead — it checks the same cache status by URL and can optionally return file listings.

Check if BitTorrent content is cached and ready for immediate download.

**Request Body:**

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `hashes` | array | Yes | Array of BitTorrent info hashes (lowercase hex strings) |

**Example Request:**

```bash
curl -X POST "https://offcloud.com/api/cache" \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"hashes":["hash1","hash2","hash3"]}'
```

**Example Response:**

```json
{
  "cachedItems": ["hash1", "hash3"]
}
```

> **Note:** Only cached hashes are returned. If a hash is absent from `cachedItems`, it is not cached.

---

## Error Responses

The API returns standard HTTP status codes along with a JSON body containing a human-readable `error` message and a machine-readable `code`.

**Example Error Response:**

```json
{
  "error": "NOAUTH",
  "code": "unauthorized"
}
```

### HTTP Status Codes

| Status Code | Description |
| --- | --- |
| `400` | Bad Request — Invalid parameters, file not downloaded yet, single-file explore, or folder/container link |
| `401` | Unauthorized — Invalid or missing API key (`NOAUTH`) |
| `403` | Forbidden — The account has no active premium membership |
| `404` | Not Found — Request ID does not exist |
| `429` | Too Many Requests — Fair use limit reached, or too many active downloads |
| `500` | Any other error (including links that cannot be added) — inspect `code` to distinguish causes |

### Error Codes `[NEW]`

Use `code` programmatically to determine what an error means; `error` text is for humans and may be reworded. New codes may be added over time, so treat unknown codes the same as `internal_error`.

#### Link or File Errors

| Code | HTTP Status | Meaning |
| --- | --- | --- |
| `invalid_link` | `500` | Source link/file cannot be added: malformed, unreadable, unsupported type, or folder link |
| `file_not_found` | `500` | The file behind the source link no longer exists |
| `container_link` | `400` | Folder or container link; nothing was added, and contained links are returned in `links` (not a dead link) |

#### Account Errors

| Code | HTTP Status | Meaning |
| --- | --- | --- |
| `unauthorized` | `401` | Invalid or missing API key |
| `not_premium` | `403` | No active premium membership, or subscription has a failed payment |
| `fair_use_limit_reached` | `429` | Monthly fair use limit used up |
| `too_many_downloads` | `429` | Too many unfinished downloads, or too many of today's added downloads have failed |
| `account_blocked` | `500` | The account is blocked |
| `storage_full` | `500` | Cloud storage is full |

#### Temporary or Server-Side Errors

| Code | HTTP Status | Meaning |
| --- | --- | --- |
| `try_again_later` | `500` | Download could not be started right now, or a supported site is temporarily unavailable |
| `not_ready` | `400` | `/api/cloud/explore` called on a download that has not finished |
| `internal_error` | `500` | Anything else |

#### Request Errors

| Code | HTTP Status | Meaning |
| --- | --- | --- |
| `bad_request` | `400` | Missing/invalid parameter, or the same source file was added again a moment ago |
| `not_found` | `404` | Unknown request ID |
| `single_file` | `400` | `/api/cloud/explore` called on a single-file download (`error`: `"Bad archive"`) — exploration not needed |

### Download Failure Codes `[NEW]`

An accepted download can still fail asynchronously, resulting in `status: "error"` in `/api/cloud/status` and `/api/cloud/history`. `errorCode` provides the stable machine-readable reason, and `message` holds the human-readable reason. These codes do not depend on the user, account, or subscription.

| `errorCode` | Meaning | File Unusable? |
| --- | --- | --- |
| `dead` | Data can no longer be obtained from the source (no sources/seeders, missing parts, or stalled before completion) | Yes |
| `damaged` | Content is unusable (corrupt and unrepairable, empty, too large, or unwanted/fake file types) | Yes |
| `password_protected` | Content is encrypted or password-protected | Yes |
| `link_unavailable` | File could not be downloaded from the source link (usually dead or unsupported; site may also be temporarily down) | Usually |
| `server_error` | Failure on Offcloud's side (e.g. storing files failed); resubmitting can succeed | No |
| `unknown` | No specific reason is known | No verdict |

---

## Additional Notes

### Request Format

`POST` requests accept both JSON and form-encoded data. When sending JSON, set the `Content-Type: application/json` header.

### Download URLs & IP Addresses

Download URLs are **not** locked to the IP address that requested them. The same URL can be fetched or streamed from a different IP (e.g., requested by a server via the API and streamed directly by a user's device).
