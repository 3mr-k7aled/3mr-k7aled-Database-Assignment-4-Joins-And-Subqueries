## Same result?

Rows returned by A: 419,597
Rows returned by B: 419,597
I ran both queries and compared them with EXCEPT in both directions A EXCEPT B returned 0 rows and B EXCEPT A returned 0 rows
and the two row counts are equal So the two result sets contain exactly the same Id, StudentNumber pairs

## Actual execution plans

The two plans have the same shape the same operators the same row counts and the same estimated subtree cost 19.634 SQL Server rewrote both queries into the same strategy it aggregates Enrollments by StudentId first, then joins the distinct students to StudentProfiles

## Operators every operator what it does, why SQL Server chose it

I read the plan from right to left It is the same for A and B The degree of parallelism is 8 and the memory grant is 51 MB
Index Scan (NonClustered) on Enrollments Logical operator Index Scan Physical operator Index Scan It reads all 2,038,870 enrollment rows
which is 70% of the cost SQL Server chose it because the query has no filter on Enrollments so every StudentId must be read
A scan of a narrow nonclustered index is cheaper than scanning the whole table and a seek is useless without a predicate
Stream Aggregate. Logical operator: Aggregate. Physical operator: Stream Aggregate. It is a local aggregate that collapses duplicate StudentId values inside each thread, so 2,038,870 rows become 419,673 rows. Stream Aggregate needs input sorted by StudentId, so the index must be delivering the rows in that order. It is cheap because it needs no hash table
Parallelism (Repartition Streams) Logical operator Repartition Stream Physical operator Parallelism
It redistributes the rows between the 8 threads so that equal StudentId values meet in the same thread
The plan is parallel because the cost is high and the global aggregate needs all the rows of a student in one thread
Hash Match (Aggregate) Logical operator Aggregate Physical operator Hash Match It is the global aggregate and removes the duplicates that were left across threads
so 419,673 rows become 419,597 rows After the repartition the rows are no longer sorted
so a hash aggregate is used It has a spill warning explained in section 5
Bitmap (Bitmap Create) Logical operator Bitmap Create. Physical operator Bitmap It builds a bitmap of the distinct StudentId values to filter the other side of the join early This is a cheap pre-filter for a parallel hash join Here it filters nothing
because every student has enrollments and all 419,597 rows pass
Index Scan (NonClustered) on StudentProfiles Logical operator Index Scan Physical operator Index Scan It reads all 419,597 students
which is 9% of the cost All students must be compared with the distinct enrolled StudentId values and there is no filter so a scan is the right access method
Parallelism (Repartition Streams) on the StudentProfiles side Logical operator Repartition Streams
Physical operator Parallelism It redistributes the student rows between threads for the join because a parallel hash join needs both inputs distributed in the same way
Hash Match (Inner Join) Logical operator Inner Join Physical operator Hash Match It joins the distinct enrolled StudentId values with StudentProfiles Both inputs are large and not sorted on the join column which is the typical case for a hash join
Parallelism (Gather Streams) Logical operator: Gather Streams Physical operator: Parallelism
It merges the 8 threads into one stream which is 3% of the cost, because the final result must go to the client as one stream.
SELECT is the last operator and returns the result

## Duplicate enrollments (where each plan removes them)

Both plans remove the duplicates before the join, on the Enrollments side, which is the right side of the plan
It happens in two steps First, the Stream Aggregate works per thread and turns 2,038,870 rows into 419,673 rows
Second, after the repartition, the Hash Match (Aggregate) turns 419,673 rows into 419,597 rows, which is exactly one row per student
Developer A wrote SELECT DISTINCT after an INNER JOIN The optimizer did not execute it literally (join first, DISTINCT after) It moved the aggregation below the join, because only StudentId is needed from Enrollments
Developer B wrote WHERE EXISTS, and the optimizer turned this semi-join into the same aggregate-then-join strategy The join itself (Hash Match Inner Join) receives only distinct student ids so it never multiplies rows

## Seek / Scan / Sort / Aggregate (which ones, on which table)

There is no Index Seek in either plan, because there is no filter and a seek is not possible.
There is an Index Scan (nonclustered) on delivery.Enrollments with 2,038,870 rows and another one on identity.StudentProfiles with 419,597 rows. There is no Table Scan, because both tables are read through a nonclustered index. There is one Sort, on the final result, for ORDER BY StudentNumber, Id. There are two Aggregates a Stream Aggregate (local) and a Hash Match (Aggregate) (global), both on the Enrollments side
The Sort and the Hash Match (Aggregate) both show the warning "Operator used tempdb to spill data"
The reason is a bad estimate: SQL Server expected 116,375 rows but 419,597 arrived, which is 360%
The memory grant of 51 MB was therefore too small
The Workfile and Worktable lines in STATISTICS IO are the trace of this spill

## STATISTICS IO and TIME

Developer A, first run. Enrollments: scan count 9, logical reads 18,541, physical reads 1, read-ahead reads 18,209. StudentProfiles: scan count 9, logical reads 2,343, physical reads 3, read-ahead reads 2,221. Worktable: logical reads 0, physical reads 0, read-ahead reads 1,262. Workfile: scan count 16, logical reads 384, physical reads 16, read-ahead reads 368. CPU time 6589 ms and elapsed time 2825 ms.
Developer B, first run. Enrollments: scan count 9, logical reads 18,541, physical reads 0. StudentProfiles: scan count 9, logical reads 2,343, physical reads 0. Worktable: logical reads 0, physical reads 0, read-ahead reads 1,254. Workfile: scan count 16, logical reads 384, physical reads 16, read-ahead reads 368. CPU time 2641 ms and elapsed time 2237 ms.
The total logical reads are identical, 21,268 for both queries, which is expected because the plans are the same. The total physical reads are 20 for A and 16 for B. A's first run was partly cold (physical reads on the real tables and large read-ahead), while B ran with the data already in cache. This is why one run is not a fair comparison, and why the five-run test in section 7 was done. CPU time is bigger than elapsed time because the plan is parallel and 8 threads work at the same time.
I measured CPU and elapsed time with SET STATISTICS TIME ON five times per query (the Messages tab showed one run of each query every time). In the order of the runs, A had CPU 6589, 6310, 4797, 5172 and 15327 ms and elapsed 2825, 2803, 2611, 2707 and 5171 ms. B had CPU 2641, 5843, 5220, 5389 and 4889 ms and elapsed 2237, 2644, 5927, 2636 and 6519 ms. The averages are: A CPU 7639.0 ms and elapsed 3223.4 ms, B CPU 4796.4 ms and elapsed 3992.6 ms. The medians are: A CPU 6310 ms and elapsed 2803 ms, B CPU 5220 ms and elapsed 2644 ms.
Both queries are noisy on this machine. A had a CPU spike of 15327 ms in its fifth run, and B's elapsed time went up to 5927 and 6519 ms in two runs. The spikes distort the averages, which is why I also give the medians. The medians are slightly lower for B, but the spread between runs is larger than the difference between A and B.
These elapsed times (about 2.2 to 6.5 s) are higher than the five-run times in section 7 (about 0.9 s) because here the 419,597 rows are also sent to the client, while the five-run test inserted them into a temp table.

## Five runs after warm-up

Both queries were warmed up first (one run each, not measured) Then each query ran 5 times, alternating which one runs first. To measure only the query itself the rows were inserted into a temp table, so drawing 419,597 rows in the grid is not part of the time
Time was taken with SYSUTCDATETIME() around each statement

| Run | Order | A elapsed (ms) | B elapsed (ms) |
| --- | ----- | -------------- | -------------- |
| 1   | A → B | 924            | 879            |
| 2   | B → A | 874            | 877            |
| 3   | A → B | 1144           | 1048           |
| 4   | B → A | 934            | 12178          |
| 5   | A → B | 891            | 904            |
| Avg |       | 953.4          | 3177.2         |

Run 5 of B (12178 ms) is an outlier. Every other B run is between 877 and 1048 ms, so the value most likely comes from something outside the query, for example a heavy tempdb spill or another process on the machine at that moment. It inflates B's average, so I keep it in the table for honesty and also give the numbers without it
The average of runs 1, 2, 3 , 4 and 5 is 958.3 ms for A and 927.0 ms for B. The median of all 5 runs is 924 ms for A and 904 ms for B
