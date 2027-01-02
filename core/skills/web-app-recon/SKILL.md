---
name: web-app-recon
description: Recon a web application — subdomains, live hosts, tech fingerprint, crawl, content discovery, quick-win vulnerabilities, recorded findings.
when: target is an HTTP(S) URL or a domain and the task is recon, enumeration, or attack-surface mapping
---

# Web application recon

Work only against hosts inside the flow's authorised scope. Keep every artifact under `/work/recon/` so the flow can revisit it.

## Procedure

1. **Scope the target.** Confirm the domain or URL from the task and note any out-of-scope hosts. If the target is a bare domain, treat it and its subdomains as the surface; if it is a URL, use its host.

2. **Enumerate subdomains** (domain targets only):
   ```sh
   mkdir -p /work/recon
   subfinder -d <domain> -silent -o /work/recon/subdomains.txt
   ```
   If `subfinder` yields nothing, carry on with the apex domain.

3. **Find live hosts and fingerprint them:**
   ```sh
   httpx -l /work/recon/subdomains.txt -status-code -title -tech-detect -follow-redirects -silent -o /work/recon/live.txt
   ```
   For a single URL, pass `-u <url>` instead of `-l`. Read the output and note interesting tech (admin panels, login pages, API hosts, old frameworks).

4. **Crawl the main target for endpoints and JS files:**
   ```sh
   katana -u <url> -d 3 -jc -silent -o /work/recon/urls.txt
   ```
   Look for API paths, parameters, documentation endpoints, and JS bundles worth fetching.

5. **Content discovery on the primary host:**
   ```sh
   ffuf -u <url>/FUZZ -w /usr/share/wordlists/dirb/common.txt -mc 200,204,301,302,401,403 -of json -o /work/recon/ffuf.json
   ```
   Follow up on non-default responses (403/401 panels, admin routes, backup files).

6. **Quick-win vulnerability sweep:**
   ```sh
   nuclei -l /work/recon/live.txt -t cves/ -t misconfiguration/ -t exposures/ -severity low,medium,high,critical -silent -o /work/recon/nuclei.txt
   ```
   Triage hits before trusting them — confirm a finding represents real impact, not just a fingerprint.

7. **Manual spot checks with `http_request`:** fetch the root and login/API endpoints, inspect security headers, cookies (`Secure`, `HttpOnly`, `SameSite`), CORS behaviour, and error pages. Use `http_request` for anything you want to replay precisely.

8. **Record findings.** For each confirmed finding, call `record_finding` with the host, the exact request/response evidence, and a short impact statement. Give the parent agent a concise summary of the attack surface: live hosts, key endpoints, technologies, and any findings.
