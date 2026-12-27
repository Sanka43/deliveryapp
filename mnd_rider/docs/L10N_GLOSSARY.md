---
title: Rider app localisation glossary (en / si / ta)
status: DRAFT v0.1, machine-drafted by Quill, not yet native-reviewed
owner: Quill (spec), Sanka (reviewers)
blocks: T5
---

# Rider app L10N glossary

Style: Sinhala in simple spoken-formal (කථන-විධිමත්) register, no literary forms. Tamil is Sri Lankan Tamil, using words riders actually hear in Sri Lanka. Where a loan word (e.g. "OTP", "COD") is how riders really speak, keep the English/Latin form.

**Risk column:** `HIGH` means money, cash, accept/reject, documents or safety. A wrong word here causes financial loss, a missed job or a safety issue, so a native reviewer must sign off. `LOW` terms need only a quick sanity check.

Every row is a draft until the "Reviewed" column is filled in by a native reviewer.

| # | Key (en) | Sinhala (si) | Tamil (ta) | Risk | Notes | Reviewed |
|---|---|---|---|---|---|---|
| 1 | Accept order | ඇණවුම පිළිගන්න | ஆர்டரை ஏற்கவும் | HIGH | Primary button. Must not be confusable with Reject. | |
| 2 | Reject order | ඇණවුම ප්‍රතික්ෂේප කරන්න | ஆர்டரை நிராகரிக்கவும் | HIGH | Check tone is not accusatory. | |
| 3 | New order | නව ඇණවුමක් | புதிய ஆர்டர் | LOW | | |
| 4 | Pickup | රැගෙන යන ස්ථානය | பெறும் இடம் | HIGH | Wrong place = wrong trip. Compare "pickup" vs "drop-off" for clarity. | |
| 5 | Drop-off | බාර දෙන ස්ථානය | ஒப்படைக்கும் இடம் | HIGH | | |
| 6 | Picked up | රැගත්තා | பெற்றுக்கொண்டேன் | HIGH | Status button, triggers customer notification. | |
| 7 | Delivered | බාර දුන්නා | ஒப்படைத்தேன் | HIGH | Final status, triggers earnings and settlement. | |
| 8 | On the way | පිටත්ව සිටිමි | வழியில் இருக்கிறேன் | LOW | | |
| 9 | Arrived | පැමිණියා | வந்துவிட்டேன் | LOW | | |
| 10 | Cash collected | මුදල් අයකර ගත්තා | பணம் வசூலித்தேன் | HIGH | Confirms cash on delivery was taken. | |
| 11 | Cash on delivery (COD) | බාර දෙන විට මුදල් ගෙවීම (COD) | டெலிவரியின் போது பணம் (COD) | HIGH | Keep "COD" in Latin script. | |
| 12 | Amount to collect | අයකර ගත යුතු මුදල | வசூலிக்க வேண்டிய தொகை | HIGH | Shown with currency, LKR/රු./ரூ. | |
| 13 | Cash in hand | අතේ ඇති මුදල | கையில் உள்ள பணம் | HIGH | Cash the rider holds and owes. | |
| 14 | Earnings | ආදායම | வருமானம் | HIGH | | |
| 15 | Today's earnings | අද ආදායම | இன்றைய வருமானம் | HIGH | | |
| 16 | Delivery fee | බෙදාහැරීමේ ගාස්තුව | டெலிவரி கட்டணம் | HIGH | | |
| 17 | Tip | ටිප්ස් | டிப்ஸ் | HIGH | Loan word is the spoken form in both languages. | |
| 18 | Bonus | අමතර දීමනාව | போனஸ் | HIGH | | |
| 19 | Settlement | බේරුම් කිරීම (ගිණුම් පියවීම) | கணக்குத் தீர்வு | HIGH | Si: use "ගිණුම් පියවීම" in UI, it is clearer to riders. Reviewer to confirm. | |
| 20 | Amount due / Pay to company | සමාගමට ගෙවිය යුතු මුදල | நிறுவனத்துக்கு செலுத்த வேண்டிய தொகை | HIGH | What the rider owes after cash collection. | |
| 21 | Payout / Withdraw | මුදල් ලබාගැනීම | பணம் பெறுதல் | HIGH | | |
| 22 | Wallet balance | මුදල් පසුම්බි ශේෂය | வாலட் இருப்பு | HIGH | | |
| 23 | Pending | ඉදිරියට ඇත | நிலுவையில் | HIGH | For amounts: "not yet paid". | |
| 24 | Document | ලේඛනය | ஆவணம் | HIGH | | |
| 25 | Driving licence | රියදුරු බලපත්‍රය | ஓட்டுநர் உரிமம் | HIGH | | |
| 26 | Vehicle registration | වාහන ලියාපදිංචි සහතිකය | வாகனப் பதிவுச் சான்றிதழ் | HIGH | | |
| 27 | Insurance | රක්ෂණය | காப்பீடு | HIGH | | |
| 28 | Document expires on | ලේඛනය කල් ඉකුත් වන දිනය | ஆவணம் காலாவதியாகும் திகதி | HIGH | Date format DD/MM/YYYY. | |
| 29 | Document expired | ලේඛනය කල් ඉකුත් වී ඇත | ஆவணம் காலாவதியாகிவிட்டது | HIGH | May block going online. | |
| 30 | Upload document | ලේඛනය උඩුගත කරන්න | ஆவணத்தைப் பதிவேற்றவும் | HIGH | | |
| 31 | Verification pending | තහවුරු කිරීම පොරොත්තුවෙන් | சரிபார்ப்பு நிலுவையில் | HIGH | | |
| 32 | Go online | ඔන්ලයින් වන්න | ஆன்லைனுக்கு வரவும் | LOW | Loan word "online" is normal in both. | |
| 33 | Go offline | ඕෆ්ලයින් වන්න | ஆஃப்லைனுக்குச் செல்லவும் | LOW | | |
| 34 | Call customer | පාරිභෝගිකයාට අමතන්න | வாடிக்கையாளரை அழைக்கவும் | LOW | | |
| 35 | Call shop | සාප්පුවට අමතන්න | கடைக்கு அழைக்கவும் | LOW | | |
| 36 | Emergency / SOS | හදිසි අවස්ථාව (SOS) | அவசரநிலை (SOS) | HIGH | Safety. Must be instantly understood. | |
| 37 | Report a problem | ගැටලුවක් වාර්තා කරන්න | பிரச்சனையைத் தெரிவிக்கவும் | HIGH | Safety path. | |
| 38 | Cancel delivery | බෙදාහැරීම අවලංගු කරන්න | டெலிவரியை ரத்து செய்யவும் | HIGH | Can affect earnings or penalties. | |
| 39 | Location permission needed | ස්ථානය භාවිතයට අවසර අවශ්‍යයි | இருப்பிட அனுமதி தேவை | HIGH | Safety and job dispatch depend on it. | |
| 40 | Delivery code (OTP) | බෙදාහැරීමේ කේතය (OTP) | டெலிவரி குறியீடு (OTP) | HIGH | Wrong handling releases goods to the wrong person. | |
| 41 | Navigate | මඟ පෙන්වන්න | வழிகாட்டு | LOW | | |
| 42 | Order history | ඇණවුම් ඉතිහාසය | ஆர்டர் வரலாறு | LOW | | |
| 43 | Rating | ඇගයීම | மதிப்பீடு | LOW | | |
| 44 | Support | සහාය | உதவி | LOW | | |
| 45 | Language | භාෂාව | மொழி | LOW | Keep this label also in English so a lost user can recover. | |

## High-risk summary

**HIGH rows:** 1, 2, 4, 5, 6, 7, 10–31, 36–40 (about 35 of 45). Beyond the glossary, every full sentence in the app that mentions money, cash, documents, accept/reject or safety also needs review. Estimated about 60–80 of the roughly 250 strings.

**Rule for T5:** all HIGH terms must use the glossary wording. Other strings may stay a machine draft until reviewed.

**Open questions for reviewers**
- #19 settlement: "ගිණුම් පියවීම" vs "බේරුම් කිරීම" (Sinhala). Which do riders say?
- #4/#5 pickup/drop-off in Tamil: confirm "பெறும் இடம்" is clear, or prefer "பிக்கப்" / "டிராப்".
- #17 Tip and #32/#33: confirm loan words are preferred.
- Currency format: "රු. 1,500" / "ரூ. 1,500" vs "LKR".

---

# Message for native reviewers (Sanka to send at T5 time)

Two copies. Send the Sinhala one to the Sinhala reviewer and the Tamil one to the Tamil reviewer. Attach the glossary table and the string list (from T5).

**English (for Sanka's reference)**
> Hi [Name], thank you for helping. We are adding Sinhala/Tamil to the BRUM rider app and I need a native, active rider to check the wording. It takes about 2–3 hours. Please read each line as a rider would see it in the app and tell me: (1) anything wrong or unnatural, (2) your preferred wording, (3) anything that could be misunderstood. Please pay most attention to the lines marked HIGH (money, cash, accept/reject, documents, safety). Reply in the same file or by voice note. Please finish by [date]. We will pay [amount] for your time.

**සිංහල**
> [නම], සහාය වීමට ස්තූතියි. අපි BRUM රයිඩර් ඇප් එකට සිංහල භාෂාව එකතු කරනවා. ඇප් එකේ තියෙන වචන ඔබ වගේ රයිඩර් කෙනෙක්ට පැහැදිලිද කියලා බලලා දෙන්න ඕන. පැය 2–3ක් විතර යනවා. පේළියෙන් පේළිය කියවලා මෙය කියන්න: (1) වැරදි හෝ අප්‍රකෘතික වචන, (2) ඔබ කැමති වචනය, (3) වැරදියට තේරුම් ගත හැකි තැන්. HIGH කියලා සලකුණු කරපු පේළි (මුදල්, පිළිගැනීම/ප්‍රතික්ෂේප, ලේඛන, ආරක්ෂාව) වලට වැඩියෙන්ම අවධානය දෙන්න. ෆයිල් එකේම හෝ voice note එකකින් පිළිතුරු දෙන්න. [දිනය] වන විට අවසන් කරන්න පුළුවන්ද? ඔබේ කාලයට [මුදල] ගෙවනවා.

**தமிழ்**
> [பெயர்], உதவியதற்கு நன்றி. BRUM ரைடர் செயலியில் தமிழ் மொழியைச் சேர்க்கிறோம். செயலியில் உள்ள சொற்கள் உங்களைப் போன்ற ரைடருக்குத் தெளிவாக இருக்கிறதா என்று பார்த்துச் சொல்ல வேண்டும். சுமார் 2–3 மணி நேரம் ஆகும். ஒவ்வொரு வரியையும் படித்து: (1) தவறான அல்லது இயல்பற்ற சொற்கள், (2) நீங்கள் விரும்பும் சொல், (3) தவறாகப் புரிந்துகொள்ளக்கூடிய இடங்கள் ஆகியவற்றைச் சொல்லுங்கள். HIGH எனக் குறிக்கப்பட்ட வரிகளில் (பணம், ஏற்பு/நிராகரிப்பு, ஆவணங்கள், பாதுகாப்பு) அதிகக் கவனம் செலுத்துங்கள். அதே கோப்பிலேயே அல்லது voice note மூலம் பதில் அளிக்கலாம். [திகதி]க்குள் முடிக்க முடியுமா? உங்கள் நேரத்துக்கு [தொகை] வழங்குவோம்.

*Note: the Sinhala/Tamil above is a machine draft by Quill. Fill [Name], [date] and [amount] before sending.*
