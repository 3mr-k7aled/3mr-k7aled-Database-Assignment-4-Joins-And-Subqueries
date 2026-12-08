
-- NO.9

SELECT
    c.Title                           AS Course,
    m.Title                           AS Module,
    l.Title                           AS Lesson,
    l.EstimatedMinutes                AS Minutes,
    CASE
        WHEN m.Id IS NULL      THEN N'Module Missing'
        WHEN l.Id IS NULL      THEN N'Lesson Missing'
        WHEN l.IsPublished = 1 THEN N'Ready'
        ELSE N'Draft'
    END                               AS Status
FROM academic.Courses AS c
LEFT JOIN content.CourseModules AS m
    ON m.CourseId = c.Id
LEFT JOIN content.Lessons AS l
    ON l.ModuleId = m.Id
ORDER BY c.Title ASC, m.SortOrder ASC, l.SortOrder ASC;


-- NO.10

SELECT
    ip.EmployeeNumber                                       AS EmployeeNo,
    u.FirstName + N' ' + u.LastName                         AS Instructor,
    ip.AcademicTitle                                        AS Title,
    c.Title                                                 AS Course,
    s.SectionCode                                           AS Section,
    DATEDIFF(MONTH, ip.HireDate,
             CAST(SYSUTCDATETIME() AS date))                AS MonthsOfService,
    CASE
        WHEN si.IsPrimary = 1 THEN N'Lead Instructor'
        ELSE N'Supporting Instructor'
    END                                                     AS Responsibility
FROM [identity].InstructorProfiles AS ip
INNER JOIN [identity].Users AS u
    ON u.Id = ip.UserId
INNER JOIN delivery.SectionInstructors AS si
    ON si.InstructorId = ip.Id
INNER JOIN delivery.Sections AS s
    ON s.Id = si.SectionId
INNER JOIN academic.Courses AS c
    ON c.Id = s.CourseId
ORDER BY ip.HireDate ASC, Instructor ASC, c.Title ASC;


-- NO.11

SELECT
    sp.StudentNumber                        AS StudentNo,
    u.FirstName + N' ' + u.LastName         AS Name,
    c.Code                                  AS Code,
    c.Title                                 AS Course,
    sec.SectionCode                         AS Section,
    c.PassingScore                          AS PassMark,
    e.FinalScore                            AS Score,
    e.FinalScore - c.PassingScore           AS Difference,
    CASE
        WHEN e.FinalScore IS NULL            THEN N'Pending'
        WHEN e.FinalScore >= c.PassingScore  THEN N'Passed'
        ELSE N'Failed'
    END                                     AS Result
FROM delivery.Enrollments AS e
INNER JOIN [identity].StudentProfiles AS sp
    ON sp.Id = e.StudentId
INNER JOIN [identity].Users AS u
    ON u.Id = sp.UserId
INNER JOIN delivery.Sections AS sec
    ON sec.Id = e.SectionId
INNER JOIN academic.Courses AS c
    ON c.Id = sec.CourseId
ORDER BY c.Title ASC, e.FinalScore DESC, sp.StudentNumber ASC;


-- NO.12

SELECT
    c.Title                                AS Course,
    s.SectionCode                          AS Section,
    s.Capacity                             AS Capacity,
    COUNT(*)                               AS SeatsTaken,
    s.Capacity                             AS SeatsLeft,
    CAST(100.0 * COUNT(*) / NULLIF(s.Capacity, 0)
       AS DECIMAL(10, 2))                  AS OccupancyPercent
FROM delivery.Sections AS s
INNER JOIN academic.Courses AS c
    ON c.Id = s.CourseId
INNER JOIN delivery.Enrollments AS e
    ON e.SectionId = s.Id
INNER JOIN ref.EnrollmentStatuses AS es
    ON es.Id = e.EnrollmentStatusId
   AND es.CountsTowardCapacity = 1
WHERE c.IsActive = 1
GROUP BY s.Id, c.Title, s.SectionCode, s.Capacity
HAVING COUNT(*) >= 20
ORDER BY OccupancyPercent DESC, s.SectionCode ASC;


-- NO.13
SELECT
    c.Code                                              AS Code,
    c.Title                                             AS Course,
    COUNT(*)                                            AS Graded,
    MAX(e.FinalScore)                                   AS Highest,
    MIN(e.FinalScore)                                   AS Lowest,
    CAST(AVG(e.FinalScore) AS DECIMAL(10, 2))           AS Average,
    SUM(CASE WHEN e.FinalScore >= c.PassingScore
             THEN 1 ELSE 0 END)                         AS Passed,
    SUM(CASE WHEN e.FinalScore <  c.PassingScore
             THEN 1 ELSE 0 END)                         AS Failed
FROM delivery.Enrollments AS e
INNER JOIN delivery.Sections AS s
    ON s.Id = e.SectionId
INNER JOIN academic.Courses AS c
    ON c.Id = s.CourseId
WHERE c.IsActive = 1
  AND e.FinalScore IS NOT NULL
GROUP BY c.Id, c.Code, c.Title
HAVING COUNT(*) >= 10
   AND AVG(e.FinalScore) >= 85
ORDER BY Average DESC, c.Code ASC 
SELECT
    c.Code                                              AS Code,
    c.Title                                             AS Course,
    COUNT(*)                                            AS Graded,
    MAX(e.FinalScore)                                   AS Highest,
    MIN(e.FinalScore)                                   AS Lowest,
    CAST(AVG(e.FinalScore) AS DECIMAL(10, 2))           AS Average,
    SUM(CASE WHEN e.FinalScore >= c.PassingScore
             THEN 1 ELSE 0 END)                         AS Passed,
    SUM(CASE WHEN e.FinalScore <  c.PassingScore
             THEN 1 ELSE 0 END)                         AS Failed
FROM delivery.Enrollments AS e
INNER JOIN delivery.Sections AS s
    ON s.Id = e.SectionId
INNER JOIN academic.Courses AS c
    ON c.Id = s.CourseId
WHERE c.IsActive = 1
  AND e.FinalScore IS NOT NULL
GROUP BY c.Id, c.Code, c.Title
HAVING COUNT(*) >= 10
   AND AVG(e.FinalScore) >= 85
ORDER BY Average DESC, c.Code ASC;


-- NO.14

SELECT
    YEAR(e.EnrolledAtUtc)                   AS Year,
    MONTH(e.EnrolledAtUtc)                  AS MonthNumber,
    DATENAME(MONTH, MIN(e.EnrolledAtUtc))   AS Month,
    COUNT(*)                                AS Enrollments,
    COUNT(DISTINCT e.StudentId)             AS Students,
    COUNT(DISTINCT s.CourseId)              AS Courses
FROM delivery.Enrollments AS e
INNER JOIN delivery.Sections AS s
    ON s.Id = e.SectionId
WHERE e.EnrolledAtUtc >= DATEFROMPARTS(YEAR(SYSUTCDATETIME()), 1, 1)
  AND e.EnrolledAtUtc <  DATEFROMPARTS(YEAR(SYSUTCDATETIME()) + 1, 1, 1)
GROUP BY YEAR(e.EnrolledAtUtc), MONTH(e.EnrolledAtUtc)
HAVING COUNT(*) >= 20
ORDER BY Year ASC, MonthNumber ASC;


-- NO.15

SELECT
    c.Code      AS Code,
    c.Title     AS Title,
    c.Price     AS Price
FROM academic.Courses AS c
WHERE c.IsActive = 1
  AND c.Price > (
        SELECT AVG(c2.Price)
        FROM academic.Courses AS c2
        WHERE c2.IsActive = 1
  )
ORDER BY c.Price DESC, c.Code ASC;

-- NO.16

SELECT
    c.Code          AS Code,
    c.Title         AS Course,
    c.CreditHours   AS CreditHours,
    c.Price         AS Price
FROM academic.Courses AS c
WHERE c.IsActive = 1
  AND c.CreditHours IN (
        SELECT DISTINCT TOP 2 c2.CreditHours
        FROM academic.Courses AS c2
        WHERE c2.IsActive = 1
        ORDER BY c2.CreditHours DESC
  )

ORDER BY c.CreditHours DESC, c.Price DESC, c.Code ASC;

-- NO.17 

SELECT
    c.Code          AS Code,
    c.Title         AS Course,
    c.CreditHours   AS CreditHours,
    c.Price         AS Price
FROM academic.Courses AS c
INNER JOIN academic.Courses AS higher
    ON higher.IsActive = 1
   AND higher.Price > c.Price
WHERE c.IsActive = 1
GROUP BY c.Id, c.Code, c.Title, c.CreditHours, c.Price
HAVING COUNT(DISTINCT higher.Price) = 1
ORDER BY c.CreditHours DESC, c.Title ASC, c.Code ASC;

-- NO.18
SELECT
    d.Name   AS Department,
    c.Code          AS Code,
    c.Title         AS Course,
    c.Price         AS Price
FROM academic.Courses AS c
INNER JOIN academic.Departments AS d
    ON d.Id = c.DepartmentId
LEFT JOIN academic.Courses AS higher
    ON higher.DepartmentId = c.DepartmentId
   AND higher.IsActive = 1
   AND higher.Price > c.Price
WHERE c.IsActive = 1
  AND higher.Id IS NULL
ORDER BY d.Name ASC, c.Title ASC, c.Code ASC;

-- NO.19

SELECT
    d.Name                                          AS Department,
    COUNT(*)                                        AS GradedCourses,
    CAST(AVG(ca.CourseAverage) AS DECIMAL(10, 2))   AS DepartmentAverage
FROM (
        SELECT
            c.Id           AS CourseId,
            c.DepartmentId AS DepartmentId,
            AVG(CAST(e.FinalScore AS DECIMAL(18, 6))) AS CourseAverage
        FROM delivery.Enrollments AS e
        INNER JOIN delivery.Sections AS s
            ON s.Id = e.SectionId
        INNER JOIN academic.Courses AS c
            ON c.Id = s.CourseId
        WHERE e.FinalScore IS NOT NULL
        GROUP BY c.Id, c.DepartmentId
     ) AS ca
INNER JOIN academic.Departments AS d
    ON d.Id = ca.DepartmentId
GROUP BY d.Id, d.Name
ORDER BY DepartmentAverage DESC, d.Name ASC;