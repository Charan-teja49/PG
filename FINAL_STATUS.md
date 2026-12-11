# Historical feature checklist

This document preserves feature notes from an earlier mock implementation. It is not a current implementation audit or a production-readiness claim. Some file paths and sample fees below belong to that earlier version. The current application uses React/Vite with Supabase; consult [README.md](README.md) and [RECOVERY-VALIDATION.md](RECOVERY-VALIDATION.md) for its actual architecture, completed checks and remaining setup.

## Earlier feature notes

### 1. ROOM MANAGEMENT MODULE

**Features recorded in the earlier checklist:**
- Room Details with all required fields (Room Number, Type, Price, Vacancy Status, Beds, Floor)
- Admin can add/edit/delete rooms (`RoomsEnhanced.tsx`)
- Admin can add/remove beds dynamically
- Admin can assign students to specific beds
- Automatic vacancy status updates (Available/Occupied/Partially Occupied)
- Room price updates reflect automatically across system
- Student view-only access to room details
- Visual bed management UI with color coding

**Files:**
- `/src/app/pages/admin/RoomsEnhanced.tsx` - Full room & bed management
- `/src/app/services/mockData.ts` - Room & Bed interfaces
- `/src/app/services/api.ts` - Room APIs with bed assignment

---

### 2. STUDENT MANAGEMENT MODULE

**Features recorded in the earlier checklist:**
- All required fields: Name, Room, College ID, Mobile, Parent Mobile, Branch, Aadhaar, Notes
- Aadhaar number masking with show/hide (`MaskedInput.tsx`)
- Aadhaar image upload with preview (`FileUpload.tsx`)
- Drag-and-drop file upload
- Duplicate prevention (College ID, Mobile, Aadhaar)
- Mobile number validation (10 digits)
- Aadhaar validation (12 digits)
- Student creation with automatic fee structure
- Edit/Delete with automatic bed unassignment
- View student details modal with full information

**Files:**
- `/src/app/pages/admin/StudentsEnhanced.tsx` - Complete student management
- `/src/app/components/MaskedInput.tsx` - Secure Aadhaar input
- `/src/app/components/FileUpload.tsx` - Image upload component

---

### 3. PAYMENT MANAGEMENT SYSTEM

**Features recorded in the earlier checklist:**
- Payment modes: Online, Cash
- Payment methods: PhonePe, Google Pay, Paytm, Bank Transfer, Other
- All payment fields: Amount, Date, Mode, Method, Received By, Notes
- Automatic balance calculation after each payment
- Payment history tracking per student
- Real-time fee status updates

### 4. HOSTEL FEE STRUCTURE

- Yearly Payment Plan: Rs.95,000
- Semester Payment Plan: Rs.47,500 x 2 (July & December)
- Advance Payment: Rs.2,000 (Non-refundable)
- Electricity Deposit: Rs.5,000
- Total Payable: Rs.102,000

---

## Current login guidance

Use `/admin/login` with the selected owner's email and the password chosen privately during owner setup. Additional staff and resident accounts need individual provisioning. No historical demo password or login account is supplied by this repository.

## Current release status

Use [RECOVERY-VALIDATION.md](RECOVERY-VALIDATION.md) for current evidence and [START-HERE.md](START-HERE.md) for local startup. Earlier completion percentages, production-ready claims, and Spring Boot/MySQL setup assumptions are retired and do not apply to this Supabase release.
