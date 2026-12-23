#!/usr/bin/env python3
"""Builds medical_glossary.json. Run: python3 Tools/build_glossary.py

STATUS: every string is a DRAFT (reviewStatus=unreviewed). Product rule: the app must not present
a language to users as verified until a native medical translator signs it off and the row's
`reviewed` list contains that language. Until then Pro language packs stay locked.

UI headers and emergency phrases are below; allergy and condition translations are merged from
Tools/i18n/<lang>.json.
"""
import json, sys, pathlib

LANGS = ["en", "de", "fr", "es", "it", "pt-BR", "pt-PT", "nl", "pl", "tr", "ja", "ko",
         "zh-Hans", "zh-Hant", "da", "no", "sv", "fi", "ar", "he", "hi"]

def row(*vals):
    if len(vals) != len(LANGS):
        sys.exit(f"expected {len(LANGS)} values, got {len(vals)}: {vals[:2]}")
    return dict(zip(LANGS, vals))

UI = {
 "blood_type": row("Blood Type","Blutgruppe","Groupe sanguin","Grupo sanguíneo","Gruppo sanguigno","Tipo sanguíneo","Grupo sanguíneo","Bloedgroep","Grupa krwi","Kan grubu","血液型","혈액형","血型","血型","Blodtype","Blodtype","Blodgrupp","Veriryhmä","فصيلة الدم","סוג דם","रक्त समूह"),
 "severe_allergies": row("Severe Allergies","Schwere Allergien","Allergies graves","Alergias graves","Allergie gravi","Alergias graves","Alergias graves","Ernstige allergieën","Ciężkie alergie","Ciddi alerjiler","重度のアレルギー","심한 알레르기","严重过敏","嚴重過敏","Alvorlige allergier","Alvorlige allergier","Allvarliga allergier","Vakavat allergiat","حساسية شديدة","אלרגיות חמורות","गंभीर एलर्जी"),
 "conditions": row("Medical Conditions","Erkrankungen","Problèmes de santé","Afecciones médicas","Condizioni mediche","Condições médicas","Condições médicas","Medische aandoeningen","Schorzenia","Tıbbi durumlar","持病","질환","医疗状况","醫療狀況","Sygdomme","Sykdommer","Sjukdomar","Sairaudet","الحالات الطبية","מצבים רפואיים","चिकित्सीय स्थितियाँ"),
 "medications": row("Medications","Medikamente","Médicaments","Medicamentos","Farmaci","Medicamentos","Medicamentos","Medicijnen","Leki","İlaçlar","服用中の薬","복용 약물","正在服用的药物","正在服用的藥物","Medicin","Medisiner","Läkemedel","Lääkkeet","الأدوية","תרופות","दवाइयाँ"),
 "emergency_contact": row("Emergency Contact","Notfallkontakt","Contact d'urgence","Contacto de emergencia","Contatto di emergenza","Contato de emergência","Contacto de emergência","Noodcontact","Kontakt alarmowy","Acil durum kişisi","緊急連絡先","비상 연락처","紧急联系人","緊急聯絡人","Nødkontakt","Nødkontakt","Nödkontakt","Hätäyhteyshenkilö","جهة الاتصال في حالات الطوارئ","איש קשר לשעת חירום","आपातकालीन संपर्क"),
 "organ_donor": row("Organ Donor","Organspender","Donneur d'organes","Donante de órganos","Donatore di organi","Doador de órgãos","Dador de órgãos","Orgaandonor","Dawca narządów","Organ bağışçısı","臓器提供者","장기 기증자","器官捐献者","器官捐贈者","Organdonor","Organdonor","Organdonator","Elinluovuttaja","متبرع بالأعضاء","תורם איברים","अंगदाता"),
 "emergency": row("Emergency","Notruf","Urgences","Emergencias","Emergenza","Emergência","Emergência","Alarmnummer","Numer alarmowy","Acil durum","緊急通報","긴급 신고","紧急电话","緊急電話","Alarm","Nødnummer","Nödnummer","Hätänumero","طوارئ","חירום","आपातकाल"),
 "ambulance": row("Ambulance","Rettungsdienst","Ambulance","Ambulancia","Ambulanza","Ambulância","Ambulância","Ambulance","Pogotowie","Ambulans","救急車","구급차","救护车","救護車","Ambulance","Ambulanse","Ambulans","Ambulanssi","إسعاف","אמבולנס","एम्बुलेंस"),
 "police": row("Police","Polizei","Police","Policía","Polizia","Polícia","Polícia","Politie","Policja","Polis","警察","경찰","警察","警察","Politi","Politi","Polis","Poliisi","شرطة","משטרה","पुलिस"),
 "fire": row("Fire","Feuerwehr","Pompiers","Bomberos","Vigili del fuoco","Bombeiros","Bombeiros","Brandweer","Straż pożarna","İtfaiye","消防","소방","消防","消防","Brandvæsen","Brannvesen","Brandkår","Palokunta","إطفاء","כיבוי אש","अग्निशमन"),
 "notes": row("Notes","Hinweise","Remarques","Notas","Note","Observações","Notas","Opmerkingen","Uwagi","Notlar","メモ","메모","备注","備註","Bemærkninger","Merknader","Anteckningar","Huomautukset","ملاحظات","הערות","टिप्पणियाँ"),
 "machine_translated": row("Machine translation","Maschinell übersetzt","Traduction automatique","Traducción automática","Traduzione automatica","Tradução automática","Tradução automática","Machinevertaling","Tłumaczenie maszynowe","Makine çevirisi","機械翻訳","기계 번역","机器翻译","機器翻譯","Maskinoversættelse","Maskinoversettelse","Maskinöversättning","Konekäännös","ترجمة آلية","תרגום מכונה","मशीन अनुवाद"),
 "directives": row("Do Not Resuscitate / Directives","Nicht wiederbeleben / Patientenverfügung","Ne pas réanimer / Directives anticipées","No reanimar / Voluntades anticipadas","Non rianimare / Disposizioni anticipate (DAT)","Não reanimar / Diretivas antecipadas","Não reanimar / Diretivas antecipadas de vontade","Niet reanimeren / Wilsverklaring","Nie reanimować / Oświadczenie pro futuro","Resüsitasyon yapılmasın / Yönergeler","蘇生を望まない / 事前指示","심폐소생술 거부 / 사전 지시","拒绝心肺复苏 / 预先医疗指示","拒絕心肺復甦 / 預立醫療指示","Må ikke genoplives / Behandlingstestamente","Skal ikke gjenopplives / Livstestament","Ej återupplivning / Önskemål om vård","Ei elvytystä / Hoitotahto","عدم الإنعاش / التوجيهات المسبقة","אין להחיות / הנחיות מקדימות","पुनर्जीवन न करें / अग्रिम निर्देश"),
}

PHRASES = {
 "need_ambulance": row("I need an ambulance","Ich brauche einen Krankenwagen","J'ai besoin d'une ambulance","Necesito una ambulancia","Ho bisogno di un'ambulanza","Preciso de uma ambulância","Preciso de uma ambulância","Ik heb een ambulance nodig","Potrzebuję karetki","Ambulansa ihtiyacım var","救急車が必要です","구급차가 필요합니다","我需要救护车","我需要救護車","Jeg har brug for en ambulance","Jeg trenger en ambulanse","Jag behöver en ambulans","Tarvitsen ambulanssin","أحتاج إلى سيارة إسعاف","דרוש לי אמבולנס","मुझे एम्बुलेंस चाहिए"),
 "severe_allergy": row("I have a severe allergy","Ich habe eine schwere Allergie","J'ai une allergie grave","Tengo una alergia grave","Ho una grave allergia","Tenho uma alergia grave","Tenho uma alergia grave","Ik heb een ernstige allergie","Mam ciężką alergię","Ciddi bir alerjim var","重度のアレルギーがあります","심한 알레르기가 있습니다","我有严重过敏","我有嚴重過敏","Jeg har en alvorlig allergi","Jeg har en alvorlig allergi","Jag har en allvarlig allergi","Minulla on vakava allergia","لدي حساسية شديدة","יש לי אלרגיה חמורה","मुझे गंभीर एलर्जी है"),
 "call_contact": row("Please call my emergency contact","Bitte rufen Sie meinen Notfallkontakt an","Veuillez appeler mon contact d'urgence","Por favor, llame a mi contacto de emergencia","Per favore chiami il mio contatto di emergenza","Por favor, ligue para meu contato de emergência","Por favor, ligue ao meu contacto de emergência","Bel alstublieft mijn noodcontact","Proszę zadzwonić do mojego kontaktu alarmowego","Lütfen acil durum kişimi arayın","緊急連絡先に連絡してください","제 비상 연락처로 전화해 주세요","请联系我的紧急联系人","請聯絡我的緊急聯絡人","Ring venligst til min nødkontakt","Vennligst ring nødkontakten min","Ring min nödkontakt, tack","Soita hätäyhteyshenkilölleni","من فضلك اتصل بجهة الاتصال في حالات الطوارئ الخاصة بي","אנא התקשרו לאיש הקשר שלי לשעת חירום","कृपया मेरे आपातकालीन संपर्क को कॉल करें"),
}

# Phase 1: English only. Phase 2 adds the other languages into the same per-id dicts.
ALLERGIES = {
 "penicillin": "Penicillin", "cephalosporins": "Cephalosporins", "sulfonamides": "Sulfonamides (sulfa drugs)",
 "macrolides": "Macrolide antibiotics", "tetracyclines": "Tetracycline antibiotics", "fluoroquinolones": "Fluoroquinolone antibiotics",
 "nsaids": "NSAIDs (e.g. ibuprofen)", "aspirin": "Aspirin", "codeine": "Codeine", "morphine": "Morphine",
 "local_anesthetics": "Local anesthetics", "iodine_contrast": "Iodine contrast dye", "latex": "Latex",
 "peanuts": "Peanuts", "tree_nuts": "Tree nuts", "milk": "Milk", "eggs": "Eggs", "wheat": "Wheat", "soy": "Soy",
 "fish": "Fish", "shellfish": "Shellfish", "sesame": "Sesame", "mustard": "Mustard", "celery": "Celery", "lupin": "Lupin",
 "sulfites": "Sulfites", "bee_venom": "Bee venom", "wasp_venom": "Wasp venom", "nickel": "Nickel",
 "chlorhexidine": "Chlorhexidine", "adhesives": "Adhesives / medical tape", "anticonvulsants": "Anticonvulsant drugs",
 "ace_inhibitors": "ACE inhibitors", "heparin": "Heparin", "general_anesthesia": "General anesthesia",
}
CONDITIONS = {
 "type1_diabetes": "Type 1 diabetes", "type2_diabetes": "Type 2 diabetes", "epilepsy": "Epilepsy", "asthma": "Asthma",
 "copd": "COPD", "pacemaker": "Pacemaker", "icd": "Implantable defibrillator (ICD)", "anticoagulant": "On blood thinners",
 "hemophilia": "Hemophilia", "von_willebrand": "Von Willebrand disease", "sickle_cell": "Sickle cell disease",
 "coronary_artery_disease": "Coronary artery disease", "heart_failure": "Heart failure", "atrial_fibrillation": "Atrial fibrillation",
 "hypertension": "High blood pressure", "stroke_history": "Previous stroke", "chronic_kidney_disease": "Chronic kidney disease",
 "dialysis": "On dialysis", "organ_transplant": "Organ transplant recipient", "immunosuppressed": "Weakened immune system",
 "cancer_treatment": "Cancer, under treatment", "hiv": "HIV", "anaphylaxis_risk": "Risk of anaphylaxis",
 "adrenal_insufficiency": "Adrenal insufficiency", "parkinson": "Parkinson's disease", "multiple_sclerosis": "Multiple sclerosis",
 "dementia": "Dementia", "cystic_fibrosis": "Cystic fibrosis", "myasthenia_gravis": "Myasthenia gravis",
 "g6pd_deficiency": "G6PD deficiency", "hearing_impairment": "Hearing impairment", "vision_impairment": "Vision impairment",
 "pregnancy": "Pregnancy", "autism": "Autism", "asplenia": "No spleen / spleen removed",
}
assert len(ALLERGIES) == 35, len(ALLERGIES)
assert len(CONDITIONS) == 35, len(CONDITIONS)

# Phase 2: draft translations of the medical terms from Tools/i18n/<lang>.json (awaiting translator
# review; the app shows the English beside them in pickers until a language is in reviewedLanguages).
allergy_rows = {k: {"en": v} for k, v in ALLERGIES.items()}
condition_rows = {k: {"en": v} for k, v in CONDITIONS.items()}
i18n = pathlib.Path(__file__).resolve().parent / "i18n"
for lang in LANGS[1:]:
    path = i18n / f"{'nb' if lang == 'no' else lang}.json"
    if not path.exists():
        continue
    terms = json.loads(path.read_text(encoding="utf-8"))
    for rows, section in ((allergy_rows, "allergies"), (condition_rows, "conditions")):
        missing = set(rows) - set(terms[section])
        if missing:
            sys.exit(f"{lang}: missing {section}: {sorted(missing)}")
        for key in rows:
            rows[key][lang] = terms[section][key]

out = {
    "schemaVersion": 1,
    "reviewStatus": "unreviewed",
    "reviewNote": "Draft translations. A language is shippable only after native medical-translator sign-off listed in `reviewedLanguages`.",
    "reviewedLanguages": [],
    "locales": ["en-US","en-GB","en-AU","en-CA","de","fr","es","it","pt-BR","pt-PT","nl","pl","tr","ja","ko",
                "zh-Hans","zh-Hant","da","no","sv","fi","ar","he","hi"],
    "localeFallback": {"en-US":"en","en-GB":"en","en-AU":"en","en-CA":"en"},
    "rtl": ["ar", "he"],
    "overrides": {
        "en-GB": {"blood_type": "Blood Group"},
        "en-AU": {"blood_type": "Blood Group"},
    },
    "ui": UI,
    "phrases": PHRASES,
    "allergies": allergy_rows,
    "conditions": condition_rows,
}
dest = pathlib.Path(__file__).resolve().parent.parent / "Packages/EmergencyCore/Sources/EmergencyCore/Resources/medical_glossary.json"
dest.write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(f"wrote glossary: {len(UI)} headers, {len(PHRASES)} phrases, {len(ALLERGIES)} allergies, {len(CONDITIONS)} conditions, {len(LANGS)} base languages")
