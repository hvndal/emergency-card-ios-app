"""Every user-visible string in the app, widgets and Watch: the key is the English text exactly as the
Swift code writes it (interpolations as %@ / %lld). The note tells translators where it appears."""

# Each entry: key -> context note. "short" in a note means it sits in a button or tab: keep it brief.
STRINGS = {
    # App name, start-up
    "Couldn't open your card": "Error screen title",
    "Unlock your iPhone and open the app again. If this keeps happening, restart your iPhone.": "Error screen body",
    # Card colour themes and block names
    "White": "Name of a card colour theme", "Black": "Name of a card colour theme",
    "Pine": "Name of a dark green card colour theme", "High Contrast": "Name of a yellow-and-black card theme",
    "emergency numbers": "Lower case, inside a sentence listing what was left off the wallpaper",
    "allergies": "Lower case, inside that list", "blood type": "Lower case, inside that list",
    "conditions": "Medical conditions; lower case, inside that list", "medicines": "Lower case, inside that list",
    "contact": "Emergency contact; lower case, inside that list", "notes": "Lower case, inside that list",
    "organ donor": "Lower case, inside that list",
    # NFC
    "Hold the top of your iPhone near the tag.": "NFC writing sheet", "Hold just one tag near the phone.": "NFC writing sheet",
    "Couldn't connect to the tag.": "NFC error", "This tag is locked or not supported.": "NFC error",
    "This tag is too small. Use a larger one, such as NTAG216.": "NFC error; keep NTAG216 as is",
    "Writing failed. Try again.": "NFC error", "Tag written.": "NFC success",
    # Reminder and Siri/Shortcuts
    "Is your emergency card still right?": "Notification title",
    "It has been six months. Check your allergies, medicines and contact.": "Notification body",
    "Show emergency card": "Name of a Shortcuts action", "Open your emergency card.": "Description of that action",
    # Added after the first audit
    "Add": "Button (icon only) that adds the typed allergy or medicine; read by VoiceOver",
    "Allergies: %@": "Small lock-screen or Watch line: %@ = allergy names, then blood type",
    "Left off to fit: %@.": "After saving a QR code or writing a tag: %@ = list of parts left out, e.g. Notes and Medicines",
    "Lock screen preview": "Screen title",
    "Show on widgets and Watch": "Menu item: use this person's card for the widgets and Apple Watch",
    "This iPhone has no voice for that language. Add one in Settings, Accessibility, Read & Speak.":
        "Status on iOS 26 and later; use Apple's localized menu names (the older string names 'Spoken Content')",
    "Wrong one? Tap the right word.": "Label scanner: the medicine found automatically may be wrong",
    "This name can mean different medicines. Check the ingredient on your pack.":
        "Warning under a suggested medicine whose brand name means something else in other countries",
    "Restricted in some countries. Check the rules before you travel.":
        "Warning under a medicine some countries restrict, e.g. codeine or stimulants",
    "Not on the wallpaper or the QR card: %@. Shorten these to fit.":
        "After saving or in the preview: these parts of the card are on neither. %@ is a list such as 'Medicines and Notes'",
    "This doesn't fit in the safe area. Use the compact clock or shorten the allergy list.":
        "Warning when allergies, blood type and numbers don't fit the lock screen and notifications can't be reduced",
    "Shortened to fit: %@.": "After saving the QR card or writing a tag: these fields were cut short. %@ is a list, e.g. 'Notes'",
    "Not all in the QR code, but printed on the card: %@.":
        "After making the printable card: the small QR code lacks these, the printed text has them. %@ is a list",
    "The details are too long for a QR code, so the printed card has none.": "After making the printable card",
    "Too much for the front of a wallet card. Shorten the allergy or condition list.":
        "No printable card was made: the front (numbers, blood type, allergies, conditions) is too full",
    "Too much for the back of a wallet card. Shorten the notes or medicine list.":
        "No printable card was made: the back (medicines, contact, notes, QR code) is too full",
    "Its details are removed from this iPhone, and widgets and Apple Watch will show %@ instead. This can't be undone.":
        "Delete confirmation for the card widgets show. %@ is another person's card name, e.g. 'Mum'",
    "Cards are kept only on this iPhone and left out of backups. A new or restored iPhone starts empty.":
        "Settings note about where cards are stored",
    # Label scanner
    "Camera is off": "Scanner error title", "Allow camera access for Emergency Card in iOS Settings.": "Scanner error body",
    "Scan a label": "Screen title", "Cancel": "Button, short",
    "%@ is %@": "First %@ = brand name, second = generic (INN) name, e.g. 'Tylenol is Paracetamol'",
    "Add this medicine": "Button", "Add as written": "Button: add the scanned word without matching it",
    "Point at the medicine's name, or tap a word.": "Scanner hint",
    "Check the result with a pharmacist or doctor.": "Small warning under scan result",
    # Editor
    "Most useful to a stranger: your allergies and someone to call.": "Tip at the top of the form",
    "This card is for": "Section header: whose card this is", "Me, Mum, Dad…": "Placeholder for whose card it is",
    "Severe allergies": "Section header", "Emergency contact": "Section header",
    "Name": "Text field: contact's name", "Phone, with country code": "Text field",
    "Medical conditions": "Section header", "Extras": "Section header for optional settings",
    "Organ donor": "Switch", "Picture": "Which drawn face appears on the card", "Adult": "Face option",
    "Child": "Face option", "No picture": "Face option", "Look": "Card colour theme picker label, short",
    "Your card": "Screen title of the form, and accessibility label of the card preview",
    "Done": "Button, short", "Blood type": "Section header and picker label",
    "Not sure": "Blood type option", "Fill in from Apple Health": "Button; 'Apple Health' is Apple's Health app name",
    "Filled in from Apple Health.": "Status", "Apple Health has no blood type to share. Pick it here instead.": "Status",
    "Couldn't read Apple Health. Pick your blood type here.": "Status",
    "Country": "Picker label: destination country", "None": "Picker option: nothing selected",
    "Second language": "Picker: a second language shown on the card",
    "Add %@, spoken there": "Button; %@ = a language name, e.g. 'Add Japanese, spoken there'",
    "Where you're going": "Section header", "The card shows that country's emergency numbers.": "Footer",
    "Anything a responder should know": "Placeholder for free notes; responder = paramedic or helper",
    "Remove translation": "Button", "I checked it is %@: use it": "Confirm button; %@ = language name",
    "Draft a translation": "Button that opens Apple's Translate", "Notes": "Section header",
    "Anyone holding your locked phone can read this. Leave out passport and insurance numbers. Translations are made by Apple and marked as machine translation.": "Footer under notes",
    "Choose from the list": "Menu of common allergies or conditions", "Or type another": "Text field",
    "Delete": "Destructive button, short", "Brand or medicine name": "Text field",
    "Scan a medicine label": "Button", "Medicines": "Section header",
    "Generic names are a draft reference, not medical advice. Check yours with a pharmacist or doctor.": "Footer",
    # Export
    "Lock screen picture": "Export option", "Sized for this iPhone": "Export option detail",
    "Save to Photos": "Button", "QR card": "Export option", "Any camera reads it, no app needed": "Export detail",
    "Wallet-size card to print": "Export option", "Fold, cut and keep in your wallet": "Export detail",
    "Make PDF": "Button", "NFC tag or bracelet": "Export option", "Anyone who taps the tag can read it": "Export detail",
    "Write tag": "Button", "Share or print the PDF": "Button",
    "To set it as your wallpaper: open Photos, choose the picture, tap Share, then Use as Wallpaper.": "How-to; use Apple's own localized names for Photos, Share and Use as Wallpaper",
    "Show it with a travel Focus": "Link; Focus is the iOS feature, use Apple's localized name",
    "Save it": "Button and screen title for exporting, short", "This iPhone": "Device name in preview",
    "Saved to Photos.": "Status", "PDF ready.": "Status",
    "That language is waiting for a translator's review.": "Error",
    "Too much for a QR code. Shorten the allergy list.": "Error",
    "Allow adding to Photos in iOS Settings, then try again.": "Error", "That didn't work. Try again.": "Error",
    # Home
    "Emergency Card": "App title in the navigation bar (the app's name)", "Settings": "Button and screen title",
    "Delete this card?": "Confirmation title",
    "Its details are removed from this iPhone. This can't be undone.": "Confirmation message",
    "No card yet": "Empty state", "Two minutes: allergies, blood type and who to call.": "Empty state",
    "Make my card": "Button, short", "Me": "Default name of the owner's own card", "Cards": "Menu title: list of people",
    "Add a person": "Menu item", "Delete this card": "Menu item", "Try it on a lock screen": "Link, short",
    "Stop": "Stop reading aloud, short", "Read aloud": "Button, short", "Edit": "Button, short",
    "Is this still right?": "Banner title", "It has been six months since you checked it.": "Banner text",
    "Yes, it is": "Banner button, short", "Update it": "Banner button, short",
    "Add an allergy, blood type or contact first.": "Status",
    "This iPhone has no voice for that language. Add one in Settings, Accessibility, Spoken Content.": "Status; use Apple's localized menu names",
    # Printed card and QR image
    "EMERGENCY CARD": "Header printed on the wallet card, capitals", "Scan: works offline": "Tiny caption under the QR", "fold": "Tiny label on the print sheet: fold here",
    "Scan with any camera": "Headline on the QR image",
    "Plain-text medical details. Works offline. No app needed.": "QR image text",
    "Never add a passport number, home address or insurance ID to a QR code on a locked screen.": "Warning on QR image",
    "DRAFT TRANSLATION": "Small red label in the preview, capitals",
    # Lock screen preview
    "This doesn't fit in the safe area. Use the compact clock, show fewer notifications, or shorten the allergy list.": "Warning",
    "Left off the wallpaper to stay clear of the clock and notifications: %@. The QR card carries them too.": "%@ = list such as 'medicines and notes'",
    "Some wording is an unreviewed draft translation and is marked on the preview.": "Info",
    "Clock": "Picker label", "Standard clock": "Segment", "Compact clock": "Segment (smaller iOS 27 lock screen clock)",
    "Notifications: %lld": "Stepper; %lld = a number", "Widget row": "Switch", "Show lock-screen UI": "Switch",
    "Show safe zones": "Switch: shows the area system UI leaves free", "Always-On dim": "Switch: Always-On Display",
    "Face": "Picker label: drawn face on the card", "Device": "Picker label", "Full screen": "Button: show the lock screen preview full screen (Apple's usual term)",
    # Onboarding
    "Your card, when you can't talk": "Intro headline 1",
    "Allergies, blood type and who to call, readable on your locked phone.": "Intro text 1",
    "It becomes your lock screen": "Intro headline 2",
    "Fill in what matters, pick a look, save the picture and set it as your wallpaper.": "Intro text 2",
    "It stays on your phone": "Intro headline 3",
    "No account, no server, no tracking. This app is not medical advice: check with a doctor or pharmacist before any medical decision.": "Intro text 3",
    "Skip": "Button, short", "Next": "Button, short", "Leave a review": "Button",
    # Focus guide
    "Once": "Section header: steps done one time", "Save your lock screen picture and set it as a new lock screen.": "Step 1",
    "Open Settings, then Focus, and add a custom Focus called Travel.": "Step 2; use Apple's localized names",
    "Under Customize Screens, choose your card's lock screen.": "Step 3; use Apple's localized name for 'Customize Screens'",
    "When you travel": "Section header",
    "Turn on Travel in Control Center. Your card is on the lock screen until you turn it off.": "Step",
    "Travel Focus": "Screen title",
    # Privacy and licences
    "Licences": "Screen title: open-source licences", "Contact support": "Link to the support page",
    "Emergency Card does not collect, send or sell any data. There are no accounts, servers, analytics or ads.": "Privacy policy",
    "What you enter is stored only on this iPhone, encrypted by iOS and left out of iCloud and device backups.": "Privacy policy",
    "If widgets are on, a short summary is kept in a shared space so it can show while the phone is locked and on your Apple Watch. Anyone who can see your lock screen can read it. Turn it off in Settings to delete it.": "Privacy policy",
    "Apple Health is only read when you tap the button, and only your blood type.": "Privacy policy",
    "The camera is only used while you scan a label. Pictures are not saved.": "Privacy policy",
    "Pictures, PDFs and NFC tags leave the app only when you save, share or write them.": "Privacy policy",
    "To delete everything, delete the app.": "Privacy policy", "Read it online": "Link", "Privacy": "Screen title",
    # Settings
    "Show card in widgets and on Apple Watch": "Switch",
    "Widgets can be read while your iPhone is locked. Turning this off deletes the shared summary.": "Footer",
    "Widgets": "Section header",
    "Touch and hold the Home Screen or Lock Screen, choose Edit or Customize, then search for Emergency Card.": "How to add a widget; use Apple's localized names",
    "Remind me every six months": "Switch",
    "Notifications are off for this app. Turn them on in iOS Settings.": "Footer",
    "A quiet nudge to check your details are still right.": "Footer", "Travel": "Section header",
    "Set up a travel Focus": "Link", "Important": "Section header",
    "Emergency Card is not a medical device and gives no medical advice. Check with a doctor or pharmacist before medical decisions. Emergency numbers, medicine names and translations are drafts: check them.": "Disclaimer",
    "Show the introduction again": "Button",
    # Watch
    "Allergies": "Watch and complication section title", "Conditions": "Watch section title",
    "Open Emergency Card on your iPhone.": "Watch empty state",
    "Allergies · %@": "Complication; %@ = blood type such as O+", "Emergency card": "Widget and control name",
    "Show blood type and allergies.": "Watch widget description",
    # Home Screen widgets
    "Open to set up": "Widget with no card yet, short", "None listed": "No allergies",
    "ALLERGIES · %@": "Lock Screen widget title, capitals; %@ = blood type",
    "ALLERGIES": "Widget title, capitals", "CALL": "Widget title above the contact, capitals",
    "No contact": "Widget", "Show allergies, blood type and who to call.": "Widget gallery description",
    "Open your card from Control Center or the Lock Screen.": "Control description",
}

# Strings iOS shows from Info.plist. key = Info.plist key.
INFO_PLIST = {
    "CFBundleDisplayName": ("Emergency Card", "Name under the Home Screen icon; keep it under about 14 characters if possible"),
    "NSHealthShareUsageDescription": ("Fill in your blood type from Apple Health when you ask. Read only, and it stays on your iPhone.", "Health permission prompt"),
    "NSHealthUpdateUsageDescription": ("Emergency Card never writes to Apple Health.", "Health permission prompt for writing; the app never writes"),
    "NSCameraUsageDescription": ("Read a medicine's name from its label. Pictures are processed on your iPhone and not saved.", "Camera permission prompt"),
    "NFCReaderUsageDescription": ("Write your emergency details onto an NFC tag you hold to your iPhone.", "NFC permission prompt"),
    "NSPhotoLibraryAddUsageDescription": ("Save your lock-screen card and QR image to Photos.", "Photos permission prompt"),
}

# App interface languages (Apple locale folder names). "en" is the source.
APP_LANGUAGES = ["de", "fr", "es", "it", "pt-BR", "pt-PT", "nl", "pl", "tr", "ja", "ko",
                 "zh-Hans", "zh-Hant", "da", "nb", "sv", "fi", "ar", "he", "hi"]
