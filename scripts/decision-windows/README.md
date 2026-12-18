# Decision windows runner kit

This directory contains the offline fixture for JPY FX tester runs with `Decision_Windows=true`. It is independent of the exact-minute news CSV. It covers the 2020–2027 Tokyo calendar years. The EA uses broker-clock test time and the existing GMT-offset and US DST files.

## Reproduce and check

Run `node scripts/decision_windows_fixture.cjs` and `node scripts/test_decision_windows.cjs` from the repository root. The generator's `--create` option writes only a missing repository fixture. It never installs or replaces a terminal file. The shipped UTF-8 file uses CRLF, no BOM and one complete snapshot per line. Verify the raw bytes before and after a run.

In an approved test slot, the runner stages the fixture create-only as `GOAT/GOAT_DecisionWindows_v1.jsonl` under the tester's Common Files root. Pin every input, ensure exclusive use of that name and keep shared news and clock files unchanged. Reject an occupied path. Keep the two builds in separate expert directories under their original filenames. Check init status, actual tick coverage, order traces and veto logs before drawing a conclusion.

A missing file, bad broker clock or missing start coverage fails an enabled JPY FX test at initialization. A later coverage gap refuses new exposure. Never score a run with missing coverage as a zero-trade result.

## Evidence and limits

The [BoJ archive](https://www.boj.or.jp/en/mopo/mpmsche_minu/past.htm) supplies 2020–2025 meeting end dates. The [published schedule](https://www.boj.or.jp/en/mopo/mpmsche_minu/index.htm) supplies 2026–2027. March and April 2020 were rescheduled and May had an additional meeting. The fixture reconstructs dates using the final calendar. It applies a uniform test score of 99 and the registered 02:00–04:30 UTC interval, including the endpoints. Its read and revision times mark fixture coverage only. The reconstruction cannot establish when past traders knew of a change, actual release times or historical trading performance.

## Time-bomb register

| ID | Owner | Renew by | Failure boundary | Required evidence |
| --- | --- | --- | --- | --- |
| EA-DW-01 | EA and calendar maintainers | 2027-10-01 | The first 15-day horizon exceeding live schedule coverage begins 2027-12-03 15:00 UTC. Valid cached coverage remains usable until its own end. | Extend the publisher schedule, API mirror, EA meeting checks, replay kit and warning dates together. Verify UTC edges, fixture hashes, new builds and the independent read before rollout. |

Live charts warn once from 2027-10-04 15:00 UTC, 60 days before the first horizon failure. Keep the October 1 renewal deadline independent of that last warning. Refresh errors include a reason and last coverage end, limited to one per hour per EA instance.
