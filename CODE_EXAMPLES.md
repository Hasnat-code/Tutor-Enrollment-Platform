# Code Examples - Using New Database Objects

## Table of Contents
1. [Using Stored Procedures](#using-stored-procedures)
2. [Using Views](#using-views)
3. [Using Functions](#using-functions)
4. [Query Patterns](#query-patterns)

---

## Using Stored Procedures

### 1. SP_RegisterTutor

**Current Implementation** (in authController.ts):
```typescript
const result = await pool.request()
  .input('username', sql.NVarChar(50), username)
  .input('password', sql.NVarChar(255), password)
  .input('firstName', sql.NVarChar(100), first_name)
  .input('lastName', sql.NVarChar(100), last_name)
  .input('email', sql.NVarChar(100), email)
  .input('phone', sql.NVarChar(15), phone)
  .input('cityId', sql.Int, city_id)
  .input('qualificationId', sql.Int, qual_id)
  .input('institutionTypeId', sql.Int, inst_id)
  .input('teachingModeId', sql.Int, mode_id)
  .input('yearsExperience', sql.Int, experienceYears)
  .input('cnicNumber', sql.NVarChar(20), cnic_number)
  .input('hourlyRate', sql.Decimal(10, 2), hourlyRate)
  .input('bio', sql.NVarChar(sql.MAX), bio)
  .input('teachingInstitution', sql.NVarChar(150), teaching_institution)
  .output('newTutorId', sql.Int)
  .execute('SP_RegisterTutor');

const tutor_id = result.output.newTutorId;
```

**Benefits**:
- ✅ CNIC validation (13 digits)
- ✅ Duplicate detection (username, email, CNIC)
- ✅ Transaction support
- ✅ Better error messages

---

### 2. SP_AddTutorSubject

**Usage Example**:
```typescript
// Add a subject to a tutor
try {
  await pool.request()
    .input('tutorId', sql.Int, 5)
    .input('subjectId', sql.Int, 3)
    .input('expertiseLevel', sql.NVarChar(50), 'Advanced')
    .execute('SP_AddTutorSubject');
  
  console.log('Subject added successfully');
} catch (err) {
  console.error('Error:', err.message); 
  // "Tutor not found" or "Subject not found" or "Tutor already assigned to this subject"
}
```

---

### 3. SP_ActivateTutor / SP_DeactivateTutor

**Usage Example**:
```typescript
// Activate a tutor (in adminController.ts)
try {
  await pool.request()
    .input('tutorId', sql.Int, tutorId)
    .execute('SP_ActivateTutor');
  
  res.json({ success: true, message: 'Tutor activated' });
} catch (err) {
  // "Tutor not found" error handled by SP
  res.status(400).json({ success: false, message: err.message });
}

// Deactivate a tutor
try {
  await pool.request()
    .input('tutorId', sql.Int, tutorId)
    .execute('SP_DeactivateTutor');
  
  res.json({ success: true, message: 'Tutor deactivated' });
} catch (err) {
  res.status(400).json({ success: false, message: err.message });
}
```

---

### 4. SP_AddTutorAvailability

**Usage Example**:
```typescript
// Add availability (called from registerTutor in authController.ts)
try {
  await pool.request()
    .input('tutorId', sql.Int, 5)
    .input('dayOfWeek', sql.NVarChar(20), 'Monday')
    .input('startTime', sql.Time, '09:00')        // TIME format
    .input('endTime', sql.Time, '17:00')          // TIME format
    .input('notes', sql.NVarChar(255), 'Available for tutoring')
    .execute('SP_AddTutorAvailability');
  
  console.log('Availability added');
} catch (err) {
  console.error('Error:', err.message);
  // "Tutor not found" or "Start time must be before end time"
}
```

---

### 5. SP_GetTutorProfile

**Usage Example**:
```typescript
// Get complete tutor profile (in adminController.ts - getTutorDetailed)
const result = await pool.request()
  .input('tutorId', sql.Int, 5)
  .execute('SP_GetTutorProfile');

// Returns 3 result sets
const tutorDetails = result.recordsets[0][0];  // Tutor info
const subjects = result.recordsets[1];          // Subjects array
const availability = result.recordsets[2];      // Availability array

console.log(tutorDetails);
// {
//   tutor_id: 5,
//   full_name: 'Ahmed Ali',
//   email: 'ahmed@example.com',
//   is_active: 1,
//   ...
// }

console.log(subjects);
// [
//   { subject_id: 1, subject_name: 'Mathematics', expertise_level: 'Advanced' },
//   { subject_id: 2, subject_name: 'Physics', expertise_level: 'Intermediate' }
// ]

console.log(availability);
// [
//   { day_of_week: 'Monday', start_time: '09:00:00', end_time: '17:00:00', notes: null },
//   { day_of_week: 'Wednesday', start_time: '14:00:00', end_time: '19:00:00', notes: null }
// ]
```

---

### 6. SP_GetDashboardStatistics

**Usage Example**:
```typescript
// Get dashboard statistics (in adminController.ts - getStatistics)
const statsResult = await pool.request()
  .execute('SP_GetDashboardStatistics');

const stats = statsResult.recordset[0];

console.log(stats);
// {
//   total_tutors: 25,
//   active_tutors: 20,
//   inactive_tutors: 5,
//   new_tutors_today: 2,
//   num_cities: 8,
//   subjects_taught: 15,
//   avg_hourly_rate: 450.50,
//   tutors_with_documents: 18
// }
```

---

## Using Views

### 1. VW_ActiveTutorsCompleteDetails

**Best For**: Displaying all active tutors with complete information

```typescript
// Get all active tutors (in tutorController.ts or adminController.ts)
const result = await pool.request()
  .query(`
    SELECT tutor_id, full_name, username, email, phone, city_name,
           years_of_experience, hourly_rate_pkr, bio, created_at,
           num_subjects
    FROM VW_ActiveTutorsCompleteDetails
    ORDER BY created_at DESC
  `);

const tutors = result.recordset;
// [
//   {
//     tutor_id: 1,
//     full_name: 'Ahmed Ali',
//     email: 'ahmed@example.com',
//     city_name: 'Karachi',
//     hourly_rate_pkr: 500,
//     num_subjects: 3,
//     ...
//   }
// ]
```

---

### 2. VW_TutorsBySubject

**Best For**: Finding tutors who teach a specific subject

```typescript
// Find all tutors teaching a specific subject
const result = await pool.request()
  .input('subjectName', sql.NVarChar, 'Mathematics')
  .query(`
    SELECT tutor_id, tutor_name, email, hourly_rate_pkr, 
           city_name, expertise_level
    FROM VW_TutorsBySubject
    WHERE subject_name = @subjectName
  `);

const tutors = result.recordset;
// [
//   {
//     tutor_id: 1,
//     tutor_name: 'Ahmed Ali',
//     hourly_rate_pkr: 500,
//     expertise_level: 'Expert',
//     ...
//   }
// ]
```

---

### 3. VW_TutorsByCity

**Best For**: Statistics and analysis by city

```typescript
// Get tutor statistics by city
const result = await pool.request()
  .query(`
    SELECT city_name, province, num_tutors,
           avg_hourly_rate, min_hourly_rate, max_hourly_rate
    FROM VW_TutorsByCity
    WHERE num_tutors > 0
    ORDER BY num_tutors DESC
  `);

const citiesStats = result.recordset;
// [
//   {
//     city_name: 'Karachi',
//     province: 'Sindh',
//     num_tutors: 12,
//     avg_hourly_rate: 450.50,
//     min_hourly_rate: 300,
//     max_hourly_rate: 800
//   }
// ]
```

---

### 4. VW_TutorAvailabilitySchedule

**Best For**: Checking tutor availability

```typescript
// Get availability for a specific tutor
const result = await pool.request()
  .input('tutorId', sql.Int, 5)
  .query(`
    SELECT day_of_week, start_time, end_time, 
           hours_available, is_available, notes
    FROM VW_TutorAvailabilitySchedule
    WHERE tutor_id = @tutorId
    ORDER BY 
      CASE WHEN day_of_week = 'Monday' THEN 1
           WHEN day_of_week = 'Tuesday' THEN 2
           -- ... etc
      END
  `);

const schedule = result.recordset;
// [
//   {
//     day_of_week: 'Monday',
//     start_time: '09:00:00',
//     end_time: '17:00:00',
//     hours_available: 8,
//     is_available: 1,
//     notes: null
//   }
// ]
```

---

### 5. VW_DashboardStats

**Best For**: Quick dashboard summary

```typescript
// Get dashboard statistics using view
const result = await pool.request()
  .query('SELECT * FROM VW_DashboardStats');

const stats = result.recordset[0];
// Same as SP_GetDashboardStatistics output
```

---

### 6. VW_InactiveTutorsReport

**Best For**: Managing inactive tutors

```typescript
// Get all inactive tutors
const result = await pool.request()
  .query(`
    SELECT tutor_id, full_name, email, phone,
           city_name, days_since_registration
    FROM VW_InactiveTutorsReport
    ORDER BY days_since_registration DESC
  `);

const inactiveTutors = result.recordset;
// [
//   {
//     tutor_id: 15,
//     full_name: 'Hassan Khan',
//     days_since_registration: 45,
//     ...
//   }
// ]
```

---

## Using Functions

### 1. Scalar Functions

**Get Experience Level**:
```typescript
const result = await pool.request()
  .input('tutorId', sql.Int, 5)
  .query('SELECT dbo.FN_GetTutorExperienceLevel(@tutorId) AS level');

const level = result.recordset[0].level; // 'Expert', 'Advanced', 'Intermediate', 'Beginner'
```

**Get Subject Count**:
```typescript
const result = await pool.request()
  .input('tutorId', sql.Int, 5)
  .query('SELECT dbo.FN_GetTutorSubjectsCount(@tutorId) AS count');

const subjectCount = result.recordset[0].count; // Number
```

**Validate CNIC**:
```typescript
const result = await pool.request()
  .input('cnic', sql.NVarChar, '3520123456789')
  .query('SELECT dbo.FN_IsValidCNIC(@cnic) AS isValid');

const isValid = result.recordset[0].isValid; // 1 (true) or 0 (false)
```

---

### 2. Table-Valued Functions

**Get Tutors by City**:
```typescript
const result = await pool.request()
  .input('cityId', sql.Int, 3)
  .query('SELECT * FROM dbo.FN_GetTutorsByCity(@cityId)');

const tutorsInCity = result.recordset;
// [
//   {
//     tutor_id: 1,
//     full_name: 'Ahmed Ali',
//     email: 'ahmed@example.com',
//     num_subjects: 3,
//     ...
//   }
// ]
```

**Get Tutors by Subject**:
```typescript
const result = await pool.request()
  .input('subjectId', sql.Int, 5)
  .query('SELECT * FROM dbo.FN_GetTutorsBySubject(@subjectId)');

const tutorsForSubject = result.recordset;
// [
//   {
//     tutor_id: 1,
//     full_name: 'Ahmed Ali',
//     expertise_level: 'Advanced',
//     ...
//   }
// ]
```

---

## Query Patterns

### 1. Filter Active Tutors by City and Subject

```typescript
const result = await pool.request()
  .input('cityName', sql.NVarChar, 'Karachi')
  .input('subjectName', sql.NVarChar, 'Mathematics')
  .query(`
    SELECT DISTINCT t.tutor_id, t.full_name, t.email,
           t.hourly_rate_pkr, t.years_of_experience
    FROM VW_ActiveTutorsCompleteDetails t
    WHERE t.city_name = @cityName
    AND t.tutor_id IN (
      SELECT tutor_id 
      FROM VW_TutorsBySubject 
      WHERE subject_name = @subjectName
    )
    ORDER BY t.hourly_rate_pkr ASC
  `);
```

---

### 2. Get Tutors with Their Details and Availability

```typescript
const result = await pool.request()
  .input('tutorId', sql.Int, 5)
  .execute('SP_GetTutorProfile');

// Process multiple result sets
const tutor = result.recordsets[0][0];
const subjects = result.recordsets[1];
const availability = result.recordsets[2];

const enrichedTutor = {
  ...tutor,
  subjects: subjects.map(s => s.subject_name),
  availability: availability.map(a => ({
    day: a.day_of_week,
    time: `${a.start_time} - ${a.end_time}`
  }))
};
```

---

### 3. Pagination with Views

```typescript
const pageNumber = 1;
const pageSize = 10;
const offset = (pageNumber - 1) * pageSize;

const result = await pool.request()
  .query(`
    SELECT tutor_id, full_name, email, hourly_rate_pkr
    FROM VW_ActiveTutorsCompleteDetails
    ORDER BY created_at DESC
    OFFSET ${offset} ROWS
    FETCH NEXT ${pageSize} ROWS ONLY
  `);
```

---

### 4. Aggregations with Views

```typescript
// Get average hourly rate by city
const result = await pool.request()
  .query(`
    SELECT city_name, AVG(CAST(hourly_rate_pkr AS FLOAT)) AS avg_rate,
           COUNT(DISTINCT tutor_id) AS tutor_count
    FROM VW_ActiveTutorsCompleteDetails
    GROUP BY city_name
    HAVING COUNT(DISTINCT tutor_id) > 3
    ORDER BY avg_rate DESC
  `);
```

---

## Error Handling Examples

### Example 1: Handle SP Registration Error

```typescript
try {
  const result = await pool.request()
    .input('username', sql.NVarChar(50), username)
    // ... other inputs
    .output('newTutorId', sql.Int)
    .execute('SP_RegisterTutor');
  
  const tutorId = result.output.newTutorId;
  
} catch (err: any) {
  // Errors from SP include:
  // - "Invalid CNIC format. Must be 13 digits."
  // - "Username already exists."
  // - "Email already registered."
  // - "CNIC already registered."
  
  if (err.message.includes('CNIC')) {
    res.status(400).json({ success: false, message: 'CNIC already in use' });
  } else if (err.message.includes('Username')) {
    res.status(400).json({ success: false, message: 'Username taken' });
  } else {
    res.status(500).json({ success: false, message: 'Registration failed' });
  }
}
```

---

## Performance Tips

1. **Use Views** for read-heavy operations (better than multiple joins)
2. **Use Stored Procedures** for complex logic with transactions
3. **Use Functions** for reusable calculations
4. **Use Indexes** (already created) for fast filtering
5. **Use OFFSET/FETCH** for pagination on large result sets
6. **Avoid N+1 queries** by using JOINS instead of loops

---

## Migration Notes

If you were previously using raw SQL:
```typescript
// OLD
const existing = await pool.request()
  .query('SELECT * FROM Tutors WHERE username = @username');

// NEW - Use SP which includes validation
const result = await pool.request()
  .input('username', sql.NVarChar(50), username)
  .input('password', sql.NVarChar(255), password)
  // ... other inputs
  .output('newTutorId', sql.Int)
  .execute('SP_RegisterTutor');
```

---
