
-- NO.1
SELECT
    c.Code                  AS Code,
    UPPER(c.Title)          AS Title,
    d.Name                  AS DepartmentName,
    c.CreditHours           AS CreditHours,
    c.Price                 AS Price
FROM academic.Courses AS c
INNER JOIN academic.Departments AS d
    ON d.Id = c.DepartmentId
WHERE c.IsActive = 1
ORDER BY c.Price DESC, c.Code ASC;

-- NO.2
SELECT
    d.Code            AS DeptCode,
    d.Name            AS Department,
    c.Code            AS CourseCode,
    c.Title           AS Course
FROM academic.Departments AS d
LEFT JOIN academic.Courses AS c
    ON c.DepartmentId = d.Id
ORDER BY d.Name ASC, Course ASC;


-- NO.3
SELECT
    s.StudentNumber                    AS StudentNo,
    u.FirstName + N' ' + u.LastName    AS FullName,
    u.Email                            AS Email,
    COALESCE(NULLIF(LTRIM(RTRIM(u.PhoneNumber)), N''),
             N'Not Provided')          AS Phone,
    s.AdmissionDate                    AS Admitted,
    DATEDIFF(DAY, s.AdmissionDate,
             CAST(SYSUTCDATETIME() AS date))   AS DaysSinceAdmission,
    s.CurrentGpa                               AS Gpa
FROM [identity].StudentProfiles AS s
INNER JOIN [identity].Users AS u
    ON u.Id = s.UserId
ORDER BY s.AdmissionDate DESC, s.StudentNumber ASC;


-- NO.4
SELECT
    c.Code          AS Code,
    c.Title         AS Course,
    c.CreditHours   AS CreditHours,
    c.Price         AS Price
FROM academic.Courses AS c
LEFT JOIN content.CourseModules AS m
    ON m.CourseId = c.Id
WHERE c.IsActive = 1
  AND m.Id IS NULL
ORDER BY c.CreditHours DESC, c.Title ASC;


--NO.5
SELECT
    s.StudentNumber                  AS StudentNo,
    i.InvoiceNumber                  AS Invoice,
    i.TotalAmount                    AS Total,
    i.PaidAmount                     AS Paid,
    i.TotalAmount - i.PaidAmount       AS Remaining,
    i.DueAtUtc                       AS DueUtc,
    DATEDIFF(DAY, CAST(SYSUTCDATETIME() AS date),
                  CAST(i.DueAtUtc AS date))      AS DaysUntilDue
FROM finance.Invoices AS i
INNER JOIN [identity].StudentProfiles AS s
    ON s.Id = i.StudentId
WHERE i.TotalAmount - i.PaidAmount > 0
ORDER BY Remaining DESC, i.InvoiceNumber ASC;


-- NO.6
SELECT
    i.InvoiceNumber                   AS Invoice,
    i.TotalAmount                     AS InvoiceTotal,
    COALESCE(p.Amount, 0)             AS Payment,
    p.PaidAtUtc                       AS PaidAtUtc,
    CASE
        WHEN p.Id IS NULL THEN N'No Qualifying Payment'
        ELSE N'Payment Recorded'
    END                               AS Status
FROM finance.Invoices AS i
LEFT JOIN finance.Payments AS p
    ON p.InvoiceId = i.Id
   AND p.Amount >= 500
ORDER BY i.InvoiceNumber ASC, p.PaidAtUtc DESC;


-- NO.7
SELECT
    c.Title                             AS Course,
    c.Code + N'-' + s.SectionCode       AS Section,
    t.Name                              AS Term,
    s.Capacity                          AS Seats,
    DATEDIFF(DAY, t.StartDate, t.EndDate) AS TermLengthDays
FROM delivery.Sections AS s
INNER JOIN academic.Courses AS c
    ON c.Id = s.CourseId
INNER JOIN delivery.AcademicTerms AS t
    ON t.Id = s.TermId
WHERE c.IsActive = 1
ORDER BY t.StartDate DESC, Section ASC;


-- NO.8
SELECT
    sp.StudentNumber                                 AS StudentNo,
    u.FirstName + N' ' + u.LastName                  AS FullName,
    sec.SectionCode                                  AS Section,
    e.EnrolledAtUtc                                  AS EnrolledAtUtc,
    e.FinalScore                                     AS FinalScore,
    COALESCE(NULLIF(LTRIM(RTRIM(e.FinalGrade)), ''),
             'Pending')                              AS Grade
FROM delivery.Enrollments AS e
INNER JOIN [identity].StudentProfiles AS sp
    ON sp.Id = e.StudentId
INNER JOIN [identity].Users AS u
    ON u.Id = sp.UserId
INNER JOIN delivery.Sections AS sec
    ON sec.Id = e.SectionId
ORDER BY e.FinalScore DESC, sp.StudentNumber ASC;