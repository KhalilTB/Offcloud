<p align="center">
  <img src="assets/icon/app_icon.png" alt="Offcloud Mobile Client Icon" width="96" />
</p>

<h1 align="center">Offcloud Mobile Client</h1>

<p align="center">
  A Flutter mobile application (Android &amp; iOS) integrating with the <a href="OFFCLOUD_API.md">Offcloud REST API</a>, built with the <strong>Warm Paper Utility</strong> design system.
</p>

## Screenshots

<table>
  <tr>
    <td align="center">
      <strong>Sign In &amp; Device Auth</strong><br />
      <img src="docs/screenshots/01_sign_in.png" alt="Sign In and OAuth Device Auth screen" width="260" />
    </td>
    <td align="center">
      <strong>Cloud Transfers</strong><br />
      <img src="docs/screenshots/02_cloud_transfers.png" alt="Cloud Transfers screen" width="260" />
    </td>
    <td align="center">
      <strong>Transfer Explorer</strong><br />
      <img src="docs/screenshots/03_transfer_explorer.png" alt="Transfer Explorer screen" width="260" />
    </td>
  </tr>
  <tr>
    <td align="center">
      <strong>Add Download</strong><br />
      <img src="docs/screenshots/04_add_download.png" alt="Add Download screen with folder link extraction" width="260" />
    </td>
    <td align="center">
      <strong>Cache Lookup</strong><br />
      <img src="docs/screenshots/05_cache_lookup.png" alt="Cache Lookup screen" width="260" />
    </td>
    <td align="center">
      <strong>Account &amp; Sites</strong><br />
      <img src="docs/screenshots/06_account_sites.png" alt="Account and Supported Sites screen" width="260" />
    </td>
  </tr>
</table>

## Screens & Features

1. **Sign In & Device Auth**
   - OAuth 2.0 Device Authorization Grant (`POST /oauth/device/code` & `POST /oauth/token`, RFC 8628) with live countdown, QR code, copyable user code, external browser authorization, and `authorization_pending` / `slow_down` / `expired_token` / `access_denied` polling states.
   - Manual Bearer API Key sign-in verified via `GET /api/account/info`, stored securely with `flutter_secure_storage`.
2. **Cloud Transfers**
   - Lists active cloud transfers (`GET /api/cloud/history`) with automatic background refresh while active transfers are running.
   - Status filtering (`All`, `Active`, `Ready`, `Failed`) with live counts, progress bars, failure `errorCode` display, pull-to-refresh, and multi-select batch removal (`POST /api/cloud/remove`).
3. **Transfer Explorer**
   - Fetches transfer status (`POST /api/cloud/status`) and detailed file metadata (`GET /api/cloud/explore/{requestId}?format=detailed`).
   - Reconstructs folder breadcrumbs strictly from `path`, displays tabular file sizes, copies direct download URLs, launches downloads, handles single-file (`single_file` / `Bad archive`) transfers, and supports deleting transfers.
4. **Add Download**
   - Queue magnet, torrent, NZB, HTTP, HTTPS, or FTP URLs (`POST /api/cloud`) or upload `.torrent` / `.nzb` files via `multipart/form-data`.
   - Automatically handles HTTP 400 `container_link` folder/container responses with selectable extracted links and individual queueing.
5. **Cache Lookup**
   - Batch magnet lookup (`POST /api/cache/info` with toggleable `includeFiles`), inline file-tree previews, direct download link fetching (`POST /api/cache/download`), and one-tap **Queue to Cloud** for uncached magnets.
6. **Account & Sites**
   - Displays account email, `user_id`, premium status, expiration date, download access (`GET /api/account/info`), Light/Dark/System appearance selector, and searchable supported video sites with live `UP`/`DOWN` status (`GET /api/sites`).

## Running & Testing

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## License

This project is licensed under the [MIT License](LICENSE).
