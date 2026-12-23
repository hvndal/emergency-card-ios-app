"""Siri phrases. ${applicationName} becomes the app's localized Home Screen name. Checked against the
translated CFBundleDisplayName for grammatical gender (see Tools/i18n/<lang>.json)."""

SOURCE = ["Show my ${applicationName}", "Open my ${applicationName}"]

PHRASES = {
    "de": ["Zeige meine ${applicationName}", "Öffne meine ${applicationName}"],
    "fr": ["Affiche ma ${applicationName}", "Ouvre ma ${applicationName}"],
    "es": ["Muestra mi ${applicationName}", "Abre mi ${applicationName}"],
    "it": ["Mostra la mia ${applicationName}", "Apri la mia ${applicationName}"],
    "pt-BR": ["Mostrar meu ${applicationName}", "Abrir meu ${applicationName}"],
    "pt-PT": ["Mostrar o meu ${applicationName}", "Abrir o meu ${applicationName}"],
    "nl": ["Toon mijn ${applicationName}", "Open mijn ${applicationName}"],
    "pl": ["Pokaż aplikację ${applicationName}", "Otwórz aplikację ${applicationName}"],   # name stays nominative
    "tr": ["${applicationName}’ımı göster", "${applicationName}’ımı aç"],   # suffix fits the name "Acil Kart"
    "ja": ["${applicationName}を表示", "${applicationName}を開いて"],
    "ko": ["${applicationName} 보여줘", "${applicationName} 열어줘"],
    "zh-Hans": ["显示我的${applicationName}", "打开我的${applicationName}"],
    "zh-Hant": ["顯示我的${applicationName}", "打開我的${applicationName}"],
    "da": ["Vis mit ${applicationName}", "Åbn mit ${applicationName}"],
    "nb": ["Vis ${applicationName}", "Åpne ${applicationName}"],
    "sv": ["Visa mitt ${applicationName}", "Öppna mitt ${applicationName}"],
    "fi": ["Näytä ${applicationName}", "Avaa ${applicationName}"],
    "ar": ["اعرض ${applicationName}", "افتح ${applicationName}"],
    "he": ["הצג את ${applicationName}", "פתח את ${applicationName}"],
    "hi": ["मेरा ${applicationName} दिखाओ", "मेरा ${applicationName} खोलो"],
}
