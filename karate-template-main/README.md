# Karate Template

Refer to the [Getting Started Guide](https://github.com/karatelabs/karate/wiki/Get-Started:-Maven-and-Gradle#github-template) for instructions.

## Persistent Karate report history

This project archives each test run’s Karate HTML report to a timestamped folder and maintains a single index page with all runs.

- Per-run archives: `reports/karate-history/run-<YYYY-MM-DD_HH-mm-ss>/`
- One-page index: `reports/karate-history/index.html`

How to generate and archive a run:

1) Execute the tests and archive the report (recommended):

```powershell
mvn verify -DfailIfNoTests=false
```

2) If you want to start from a clean reports directory first (ensures stats only reflect this run), do:

```powershell
mvn clean verify -DfailIfNoTests=false
```

Notes:
- The archive step runs in the `verify` phase and will copy `target/karate-reports` into `reports/karate-history/run-<timestamp>` and update the history index.
- The index shows date/time, pass/fail counts, elapsed time, and a link to the full Karate summary for that run.
- All previous runs remain intact; new runs are always appended to the top of the index.

### Clear history

Two options:

- From the history page (`reports/karate-history/index.html`), use:
	- "Download Clear Script" to get `clear-history.ps1` (Windows PowerShell)
	- "Copy Clear Command" to copy a Maven one-liner that clears the folder

- Or run manually in a terminal (Windows PowerShell):

```powershell
mvn -q -Pclear-karate-history antrun:run
```

This removes the entire `reports/karate-history` directory. Run `mvn verify` again to regenerate a fresh index.
