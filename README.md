# Maqad · مقعد

**Table reservation platform for restaurants and cafés.**

| | |
| --- | --- |
| Developer | Eng. Seham Ahmed Alqahtani |
| Website | https://maqad.app |
| Version | 1.0 (November 2026) |
| License | Proprietary. All rights reserved. |

© 2026 Seham Ahmed Alqahtani. All rights reserved.
No part of this software may be copied, modified, distributed or used commercially without written permission from the developer.

---

## English

### Overview

Maqad is a multi-tenant reservation platform. Each venue gets its own booking link, branding and management dashboard.

**For guests**

- Book a table from one link, with no app and no account.
- See available times only, by seating type, day and party size.
- Get a booking code and a personal booking page with a countdown and session length.
- Find, view or cancel a booking later by phone number or booking code.
- Add the booking to the phone calendar.
- Read and accept the venue's policies before booking.

**For venues**

- Bookings are confirmed instantly and automatically against real table capacity.
- Capacity is enforced on the server, including simultaneous bookings.
- Live dashboard: today's bookings, load by time, arrived / no-show / done, session extension, one-tap call.
- Manual bookings for phone and walk-in guests.
- Self-service settings: hours, seating types, tables per type, session length, grace period, policies, closed days and weekly closed hours.
- 24-hour venues and after-midnight hours are supported.

**Loyalty points (Walaa)**

- 1 SAR = 1 point, added by the venue from the bill amount.
- Each venue sets its own rewards (for example 100 points = free coffee).
- Guests check their balance and progress by phone number; redemption is confirmed by staff.

**No-show protection**

- A booking that is not checked in within the venue's grace period (15 minutes by default) no longer holds the table, so the slot becomes available again.
- A phone number marked "no-show" a set number of times in the last 180 days (4 by default, configurable per venue, 0 to disable) can no longer book through the link. Staff bookings are never blocked.
- The dashboard flags repeat no-shows, lets the venue lift a block, and offers a one-tap WhatsApp reminder for bookings in the next 3 hours.
- All rules are enforced inside the database (`supabase/noshow.sql`, run after `security.sql`). Guests only see a general message, never counts or other people's data.

**Offer pages**

- A private page per prospective venue (for example `/odd/`) that combines the venue's branding with Walaa.
- Includes an interactive demo of booking and points that saves nothing, market figures with sources, a comparison and pricing.
- Not indexed by search engines.

**Catering order page (concept)**

- `/zawiya/` is a one-page concept for a café with a catering service: menu with prices and calories, live open/closed status, hours and address.
- Guests pick a catering package, date and occasion; the page prepares a formatted order and opens it in WhatsApp to the venue's published number. No data is stored.
- `/zawiya/book/` shows the same seat map booking flow in the venue's colours (illustrative floor plan).

**Venue website concept**

- `/odd/site/` is a one-page website concept for a venue: hero with live open/closed status, menu with prices, seating zones linking to the seat map, hours and links.
- It is clearly labelled as a proposal and is not the venue's official site.

**Seat map booking (prototype)**

- `/odd/book/` lets a customer pick a day, party size and time, then choose a specific table on an illustrated floor plan of the venue.
- Tables too small for the party or already booked are disabled. Sessions follow the venue's session length.
- Prototype only: the floor plan is approximate and bookings are not saved.

**Receipt points (prototype)**

- `/odd/points/` lets a customer scan the ZATCA QR code printed on any simplified tax invoice, or pick a photo of it.
- The page reads the seller VAT number, invoice time, total and VAT from the QR, and awards points on the amount before VAT.
- Only invoices whose VAT number is in the venue's allowed list are accepted (a venue may have more than one VAT number).
- Each invoice counts once, and invoices in quiet hours earn double points.
- Prototype only: points are stored on the customer's device. QR decoding uses jsQR (Apache 2.0).

### Technology

- Front end: HTML, CSS and JavaScript (no build step), hosted on GitHub Pages.
- Back end: Supabase (PostgreSQL, Auth, Realtime).
- Security: Row Level Security on every table. All booking rules run in database functions, not in the browser. Hourly per-device limits on lookups and online bookings.
- Performance: the dashboard updates live over WebSocket (Supabase Realtime) and patches its local cache from each change; guest pages cache availability and pause updates while hidden.
- Domain and DNS: Cloudflare.

### Project structure

| Path | Purpose |
| --- | --- |
| `index.html` | Page structure |
| `404.html` | Copy of `index.html`, enables clean venue links such as `/venue` on GitHub Pages |
| `style.css` | Design and theme |
| `app.js` | Booking and dashboard logic |
| `config.js` | Public connection settings (project URL and public key only) |
| `logos/` | Venue and brand logos |
| `odd/` | Private offer page for a venue (not indexed by search engines) |
| `supabase/` | Database schema, policies and functions |

### Security note

This repository contains no passwords, private keys or customer data.
The key in `config.js` is the public client key, which is safe to expose by design; access is controlled by Row Level Security in the database.
Private keys and account credentials are never stored in the code.

---

## العربية

### نبذة

«مقعد» منصة حجز طاولات للمطاعم والكوفيهات. لكل مكان رابط حجز خاص، بهويته وشعاره، ولوحة إدارة مستقلة.

**للعميل**

- الحجز من رابط واحد، بدون تطبيق وبدون إنشاء حساب.
- عرض الأوقات المتاحة فقط، حسب نوع الجلسة واليوم وعدد الأشخاص.
- رقم حجز وصفحة خاصة بالحجز، فيها العد التنازلي ومدة الجلسة.
- الرجوع للحجز أو إلغاؤه في أي وقت برقم الجوال أو رقم الحجز.
- إضافة الموعد لتقويم الجوال.
- الاطلاع على سياسات المكان والموافقة عليها قبل الحجز.

**للمكان**

- تأكيد فوري وتلقائي حسب الطاولات المتاحة، بدون تدخل بشري.
- منع تجاوز الطاقة من قاعدة البيانات، حتى مع الحجوزات المتزامنة.
- لوحة مباشرة: حجوزات اليوم، الضغط حسب الوقت، وصل / لم يحضر / انتهى، تمديد الجلسة، والاتصال بالعميل بضغطة.
- إضافة حجوزات يدوية للاتصالات والزوار.
- إعدادات ذاتية: المواعيد، أنواع الجلسات، عدد الطاولات، مدة الجلسة، مهلة التأخير، السياسات، أيام وساعات الإغلاق.
- دعم العمل ٢٤ ساعة والمواعيد بعد منتصف الليل.

**نقاط الولاء (ولاء)**

- كل ١ ريال = نقطة، يضيفها المكان حسب مبلغ الفاتورة.
- كل مكان يحدد مكافآته (مثل: ١٠٠ نقطة = قهوة مجانية).
- العميل يشوف رصيده وتقدمه برقم جواله، والاستبدال يؤكده الموظف.

**الحماية من الغياب**

- الحجز اللي ما يُسجَّل وصول صاحبه خلال مهلة التأخير (١٥ دقيقة افتراضياً) ما يمسك الطاولة، فيرجع الوقت متاح لغيره.
- الرقم اللي تسجّل عليه «ما حضر» عدد معيّن من المرات خلال آخر ١٨٠ يوم (٤ افتراضياً، ويتعدل لكل مكان، و٠ يلغي القفل) ما يقدر يحجز من الرابط. حجوزات الموظف ما تتقفل أبداً.
- لوحة المكان تنبّه على تكرار الغياب، وتسمح برفع الحظر، وفيها زر تذكير بالواتساب للحجوزات خلال الثلاث ساعات الجاية.
- كل القواعد تنفَّذ داخل قاعدة البيانات (`supabase/noshow.sql`، يُشغَّل بعد `security.sql`). والعميل يشوف رسالة عامة فقط، بدون أعداد أو بيانات أحد.

**صفحات العروض**

- صفحة خاصة لكل مكان نعرض عليه الخدمة (مثل `/odd/`)، تجمع هوية المكان مع ولاء.
- فيها تجربة تفاعلية للحجز والنقاط لا تحفظ أي بيانات، وأرقام السوق بمصادرها، ومقارنة وأسعار.
- لا تظهر في محركات البحث.

**صفحة طلب الضيافة (نموذج)**

- صفحة `/zawiya/` نموذج لكوفي عنده خدمة ضيافة: المنيو بالأسعار والسعرات، و«مفتوح الآن» لحظياً، والدوام والعنوان.
- العميل يختار باقة الضيافة والتاريخ والمناسبة، والصفحة تجهز الطلب مرتب وتفتحه في واتساب على رقم المكان المنشور. ما تنحفظ أي بيانات.
- صفحة `/zawiya/book/` تعرض نفس حجز المقاعد على المخطط بألوان المكان (مخطط تخيّلي).

**نموذج موقع للمكان**

- صفحة `/odd/site/` نموذج موقع من صفحة وحدة: واجهة تعرض «مفتوح الآن» لحظياً، والمنيو بالأسعار، ومناطق الجلسات مربوطة بمخطط الحجز، والدوام والروابط.
- مكتوب عليها بوضوح إنها نموذج مقترح، وليست الموقع الرسمي للمكان.

**حجز المقاعد على المخطط (نسخة تجربة)**

- صفحة `/odd/book/` يختار فيها العميل اليوم وعدد الأشخاص والوقت، وبعدها يختار طاولة محددة على مخطط مرسوم للمكان.
- الطاولات المحجوزة أو الأصغر من عدد الأشخاص تكون مقفلة، ومدة الجلسة حسب سياسة المكان.
- نسخة تجربة: المخطط تقريبي والحجوزات ما تنحفظ.

**نقاط الفاتورة (نسخة تجربة)**

- صفحة `/odd/points/` يصوّر فيها العميل باركود هيئة الزكاة المطبوع على أي فاتورة ضريبية مبسطة، أو يختار صورته.
- تقرأ الصفحة من الباركود الرقم الضريبي للبائع ووقت الفاتورة والإجمالي والضريبة، وتحسب النقاط على المبلغ قبل الضريبة.
- تنقبل فقط الفواتير اللي رقمها الضريبي ضمن أرقام المكان المسموحة (المنشأة ممكن يكون لها أكثر من رقم).
- كل فاتورة تنحسب مرة وحدة، والفواتير في الأوقات الهادية نقاطها مضاعفة.
- نسخة تجربة: النقاط تنحفظ في جهاز العميل. قراءة الباركود بمكتبة jsQR (رخصة Apache 2.0).

### التقنيات

- الواجهة: HTML وCSS وJavaScript، مستضافة على GitHub Pages.
- الخادم وقاعدة البيانات: Supabase (PostgreSQL وAuth وRealtime).
- الأمان: صلاحيات على مستوى الصفوف (RLS) لكل الجداول، وكل قواعد الحجز تُنفَّذ داخل دوال قاعدة البيانات، مع حد بالساعة لكل جهاز على البحث والحجز.
- الأداء: لوحة الإدارة تتحدث لحظياً عبر WebSocket وتحدّث الكاش من كل تغيير، وصفحة العميل تحفظ الأوقات المتاحة وتوقف التحديث وهي بالخلفية.
- الدومين: Cloudflare.

### ملاحظة أمنية

لا يحتوي هذا المستودع على أي كلمات مرور أو مفاتيح خاصة أو بيانات عملاء. المفتاح الموجود في `config.js` هو المفتاح العام المخصص للمتصفح، والحماية تتم عبر صلاحيات قاعدة البيانات.

---

<p align="center">
  <b>مقعد · Maqad</b><br>
  Designed and developed by <b>Eng. Seham Alqahtani</b><br>
  <a href="https://maqad.app">maqad.app</a>
</p>
