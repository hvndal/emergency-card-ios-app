#!/usr/bin/env python3
"""Builds inn_drugs.json (brand -> WHO INN). Run: python3 Tools/build_inn.py

reviewStatus stays "unreviewed" until a pharmacist checks every row against WHO INN lists
(and the national brand registers named in `countries`). Never present as verified before then.
Line format:  Brand | INN (WHO) | US/alt name (optional)
Combination products are written "A + B" and flagged combo=true automatically.
"""
import json, sys, pathlib

RAW = """
Tylenol|Paracetamol|Acetaminophen
Tylenol with Codeine|Paracetamol + Codeine
Panadol|Paracetamol|Acetaminophen
Crocin|Paracetamol|Acetaminophen
Calpol|Paracetamol|Acetaminophen
Dolo|Paracetamol|Acetaminophen
Dolo-Neurobion|Diclofenac + Thiamine + Pyridoxine + Cyanocobalamin
Doliprane|Paracetamol|Acetaminophen
Efferalgan|Paracetamol|Acetaminophen
Perfalgan|Paracetamol|Acetaminophen
Advil|Ibuprofen
Motrin|Ibuprofen
Nurofen|Ibuprofen
Brufen|Ibuprofen
Aleve|Naproxen
Naprosyn|Naproxen
Aspirin|Acetylsalicylic acid
Disprin|Acetylsalicylic acid
Ecotrin|Acetylsalicylic acid
Voltaren|Diclofenac
Voltarol|Diclofenac
Cataflam|Diclofenac
Celebrex|Celecoxib
Arcoxia|Etoricoxib
Mobic|Meloxicam
Feldene|Piroxicam
Indocin|Indometacin|Indomethacin
Toradol|Ketorolac
Ponstan|Mefenamic acid
Ultram|Tramadol
Tramal|Tramadol
OxyContin|Oxycodone
Percocet|Oxycodone + Paracetamol|Oxycodone + Acetaminophen
Vicodin|Hydrocodone + Paracetamol|Hydrocodone + Acetaminophen
Norco|Hydrocodone + Paracetamol|Hydrocodone + Acetaminophen
Panadeine|Paracetamol + Codeine|Acetaminophen + Codeine
MS Contin|Morphine
Duragesic|Fentanyl
Durogesic|Fentanyl
Subutex|Buprenorphine
Suboxone|Buprenorphine + Naloxone
Narcan|Naloxone
Lyrica|Pregabalin
Neurontin|Gabapentin
Cymbalta|Duloxetine
Imitrex|Sumatriptan
Maxalt|Rizatriptan
Zomig|Zolmitriptan
Lipitor|Atorvastatin
Atocor|Atorvastatin
Zocor|Simvastatin
Crestor|Rosuvastatin
Pravachol|Pravastatin
Zetia|Ezetimibe
Tricor|Fenofibrate
Plavix|Clopidogrel
Brilinta|Ticagrelor
Effient|Prasugrel
Coumadin|Warfarin
Marevan|Warfarin
Jantoven|Warfarin
Eliquis|Apixaban
Xarelto|Rivaroxaban
Pradaxa|Dabigatran etexilate
Lixiana|Edoxaban
Savaysa|Edoxaban
Clexane|Enoxaparin
Lovenox|Enoxaparin
Fragmin|Dalteparin
Norvasc|Amlodipine
Istin|Amlodipine
Zestril|Lisinopril
Prinivil|Lisinopril
Vasotec|Enalapril
Capoten|Captopril
Tritace|Ramipril
Altace|Ramipril
Cozaar|Losartan
Diovan|Valsartan
Micardis|Telmisartan
Atacand|Candesartan
Avapro|Irbesartan
Benicar|Olmesartan
Entresto|Sacubitril + Valsartan
Lopressor|Metoprolol
Toprol-XL|Metoprolol
Betaloc|Metoprolol
Tenormin|Atenolol
Concor|Bisoprolol
Zebeta|Bisoprolol
Coreg|Carvedilol
Inderal|Propranolol
Lasix|Furosemide|Frusemide
Aldactone|Spironolactone
Lanoxin|Digoxin
Cordarone|Amiodarone
Pacerone|Amiodarone
Multaq|Dronedarone
Nitrostat|Glyceryl trinitrate|Nitroglycerin
Isordil|Isosorbide dinitrate
Imdur|Isosorbide mononitrate
Ranexa|Ranolazine
Catapres|Clonidine
Adalat|Nifedipine
Cardizem|Diltiazem
Calan|Verapamil
Isoptin|Verapamil
Persantine|Dipyridamole
Aggrenox|Acetylsalicylic acid + Dipyridamole
Trental|Pentoxifylline
Viagra|Sildenafil
Cialis|Tadalafil
Revatio|Sildenafil
Adcirca|Tadalafil
Tracleer|Bosentan
Letairis|Ambrisentan
Opsumit|Macitentan
Glucophage|Metformin
Glycomet|Metformin
Januvia|Sitagliptin
Janumet|Sitagliptin + Metformin
Jardiance|Empagliflozin
Farxiga|Dapagliflozin
Forxiga|Dapagliflozin
Invokana|Canagliflozin
Ozempic|Semaglutide
Wegovy|Semaglutide
Rybelsus|Semaglutide
Victoza|Liraglutide
Saxenda|Liraglutide
Trulicity|Dulaglutide
Mounjaro|Tirzepatide
Zepbound|Tirzepatide
Byetta|Exenatide
Amaryl|Glimepiride
Diamicron|Gliclazide
Glucotrol|Glipizide
Actos|Pioglitazone
Lantus|Insulin glargine
Toujeo|Insulin glargine
Basaglar|Insulin glargine
Levemir|Insulin detemir
Tresiba|Insulin degludec
NovoRapid|Insulin aspart
NovoLog|Insulin aspart
Humalog|Insulin lispro
Apidra|Insulin glulisine
Humulin|Insulin human|Human insulin
Actrapid|Insulin human|Human insulin
Novolin|Insulin human|Human insulin
Mixtard|Insulin human (biphasic isophane)|Human insulin (biphasic isophane)
GlucaGen|Glucagon
Baqsimi|Glucagon
Ventolin|Salbutamol|Albuterol
ProAir|Salbutamol|Albuterol
Proventil|Salbutamol|Albuterol
Asmol|Salbutamol|Albuterol
Atrovent|Ipratropium bromide
Spiriva|Tiotropium
Seretide|Salmeterol + Fluticasone
Advair|Salmeterol + Fluticasone
Symbicort|Budesonide + Formoterol
Pulmicort|Budesonide
Flovent|Fluticasone
Flixotide|Fluticasone
Flonase|Fluticasone
Nasonex|Mometasone
Qvar|Beclometasone|Beclomethasone
Singulair|Montelukast
Foradil|Formoterol
Serevent|Salmeterol
Zyrtec|Cetirizine
Zyrtec Itchy Eye|Ketotifen
Zyrtec-D|Cetirizine + Pseudoephedrine
Claritin|Loratadine
Claritin Eye|Ketotifen
Allegra|Fexofenadine
Allegra Anti-Itch|Diphenhydramine
Telfast|Fexofenadine
Aerius|Desloratadine
Xyzal|Levocetirizine
Benadryl|Diphenhydramine
Piriton|Chlorphenamine|Chlorpheniramine
Phenergan|Promethazine
Mucinex|Guaifenesin
EpiPen|Epinephrine|Adrenaline
Anapen|Epinephrine|Adrenaline
Jext|Epinephrine|Adrenaline
Emerade|Epinephrine|Adrenaline
Auvi-Q|Epinephrine|Adrenaline
Nexium|Esomeprazole
Prilosec|Omeprazole
Losec|Omeprazole
Prevacid|Lansoprazole
Protonix|Pantoprazole
Controloc|Pantoprazole
Pariet|Rabeprazole
Aciphex|Rabeprazole
Pepcid|Famotidine
Zofran|Ondansetron
Motilium|Domperidone
Reglan|Metoclopramide
Maxolon|Metoclopramide
Imodium|Loperamide
Lomotil|Diphenoxylate + Atropine
Dulcolax|Bisacodyl
Dulcolax Pico|Sodium picosulfate
Dulcolax Stool Softener|Docusate sodium
Movicol|Macrogol
Miralax|Macrogol|Polyethylene glycol
Duphalac|Lactulose
Buscopan|Hyoscine butylbromide|Scopolamine butylbromide
Colofac|Mebeverine
Bentyl|Dicycloverine|Dicyclomine
Creon|Pancreatin|Pancrelipase
Lialda|Mesalazine|Mesalamine
Asacol|Mesalazine|Mesalamine
Humira|Adalimumab
Remicade|Infliximab
Urso|Ursodeoxycholic acid
Ursofalk|Ursodeoxycholic acid
Questran|Colestyramine|Cholestyramine
Pepto-Bismol|Bismuth subsalicylate
Dramamine|Dimenhydrinate
Dramamine Less Drowsy|Meclozine|Meclizine
Bonine|Meclozine|Meclizine
Stemetil|Prochlorperazine
Diamox|Acetazolamide
Amoxil|Amoxicillin
Augmentin|Amoxicillin + Clavulanic acid
Keflex|Cefalexin|Cephalexin
Ceftin|Cefuroxime
Zinnat|Cefuroxime
Rocephin|Ceftriaxone
Zithromax|Azithromycin
Z-Pak|Azithromycin
Biaxin|Clarithromycin
Klacid|Clarithromycin
Cipro|Ciprofloxacin
Ciproxin|Ciprofloxacin
Levaquin|Levofloxacin
Avelox|Moxifloxacin
Bactrim|Sulfamethoxazole + Trimethoprim|Co-trimoxazole
Septrin|Sulfamethoxazole + Trimethoprim|Co-trimoxazole
Flagyl|Metronidazole
Vibramycin|Doxycycline
Cleocin|Clindamycin
Dalacin|Clindamycin
Macrobid|Nitrofurantoin
Zyvox|Linezolid
Diflucan|Fluconazole
Lamisil|Terbinafine
Valtrex|Valaciclovir|Valacyclovir
Zovirax|Aciclovir|Acyclovir
Tamiflu|Oseltamivir
Xofluza|Baloxavir marboxil
Paxlovid|Nirmatrelvir + Ritonavir
Truvada|Emtricitabine + Tenofovir disoproxil
Descovy|Emtricitabine + Tenofovir alafenamide
Biktarvy|Bictegravir + Emtricitabine + Tenofovir alafenamide
Tivicay|Dolutegravir
Triumeq|Abacavir + Dolutegravir + Lamivudine
Malarone|Atovaquone + Proguanil
Lariam|Mefloquine
Coartem|Artemether + Lumefantrine
Plaquenil|Hydroxychloroquine
Stromectol|Ivermectin
Rifadin|Rifampicin|Rifampin
Prozac|Fluoxetine
Zoloft|Sertraline
Lustral|Sertraline
Lexapro|Escitalopram
Cipralex|Escitalopram
Celexa|Citalopram
Paxil|Paroxetine
Seroxat|Paroxetine
Effexor|Venlafaxine
Pristiq|Desvenlafaxine
Wellbutrin|Bupropion
Zyban|Bupropion
Remeron|Mirtazapine
Elavil|Amitriptyline
Abilify|Aripiprazole
Zyprexa|Olanzapine
Seroquel|Quetiapine
Risperdal|Risperidone
Clozaril|Clozapine
Invega|Paliperidone
Latuda|Lurasidone
Lithobid|Lithium carbonate
Camcolit|Lithium carbonate
Epilim|Valproic acid|Valproate
Depakote|Valproic acid|Divalproex
Lamictal|Lamotrigine
Tegretol|Carbamazepine
Keppra|Levetiracetam
Topamax|Topiramate
Dilantin|Phenytoin
Epanutin|Phenytoin
Trileptal|Oxcarbazepine
Vimpat|Lacosamide
Xanax|Alprazolam
Valium|Diazepam
Ativan|Lorazepam
Temesta|Lorazepam
Klonopin|Clonazepam
Rivotril|Clonazepam
Buccolam|Midazolam
Ambien|Zolpidem
Stilnox|Zolpidem
Lunesta|Eszopiclone
Imovane|Zopiclone
Circadin|Melatonin
Ritalin|Methylphenidate
Concerta|Methylphenidate
Adderall|Amfetamine + Dexamfetamine|Amphetamine + Dextroamphetamine
Vyvanse|Lisdexamfetamine
Strattera|Atomoxetine
Provigil|Modafinil
Nuvigil|Armodafinil
Aricept|Donepezil
Namenda|Memantine
Exelon|Rivastigmine
Sinemet|Levodopa + Carbidopa
Madopar|Levodopa + Benserazide
Requip|Ropinirole
Mirapex|Pramipexole
Azilect|Rasagiline
Rilutek|Riluzole
Copaxone|Glatiramer acetate
Tecfidera|Dimethyl fumarate
Gilenya|Fingolimod
Ocrevus|Ocrelizumab
Tysabri|Natalizumab
Revia|Naltrexone
Antabuse|Disulfiram
Chantix|Varenicline
Champix|Varenicline
Synthroid|Levothyroxine
Eltroxin|Levothyroxine
Euthyrox|Levothyroxine
Levoxyl|Levothyroxine
Tapazole|Thiamazole|Methimazole
Neo-Mercazole|Carbimazole
Cytomel|Liothyronine
Medrol|Methylprednisolone
Cortef|Hydrocortisone
Florinef|Fludrocortisone
Fosamax|Alendronic acid|Alendronate
Actonel|Risedronic acid|Risedronate
Boniva|Ibandronic acid|Ibandronate
Prolia|Denosumab
Forteo|Teriparatide
Evista|Raloxifene
Premarin|Conjugated estrogens
Yaz|Drospirenone + Ethinylestradiol
Marvelon|Desogestrel + Ethinylestradiol
Microgynon|Levonorgestrel + Ethinylestradiol
Mirena|Levonorgestrel
Plan B|Levonorgestrel
Norlevo|Levonorgestrel
Cerazette|Desogestrel
Depo-Provera|Medroxyprogesterone acetate
Nexplanon|Etonogestrel
NuvaRing|Etonogestrel + Ethinylestradiol
Clomid|Clomifene|Clomiphene
Nolvadex|Tamoxifen
Arimidex|Anastrozole
Femara|Letrozole
Proscar|Finasteride
Propecia|Finasteride
Flomax|Tamsulosin
Avodart|Dutasteride
Detrol|Tolterodine
Vesicare|Solifenacin
Betmiga|Mirabegron
Myrbetriq|Mirabegron
Ditropan|Oxybutynin
Zyloprim|Allopurinol
Uloric|Febuxostat
Colcrys|Colchicine
Lioresal|Baclofen
Zanaflex|Tizanidine
Flexeril|Cyclobenzaprine
Robaxin|Methocarbamol
Dantrium|Dantrolene
Imuran|Azathioprine
CellCept|Mycophenolate mofetil
Prograf|Tacrolimus
Neoral|Ciclosporin|Cyclosporine
Sandimmune|Ciclosporin|Cyclosporine
Rapamune|Sirolimus
Arava|Leflunomide
Enbrel|Etanercept
Xeljanz|Tofacitinib
Dupixent|Dupilumab
Xolair|Omalizumab
Glivec|Imatinib
Gleevec|Imatinib
Herceptin|Trastuzumab
Revlimid|Lenalidomide
Xtandi|Enzalutamide
Zytiga|Abiraterone acetate
Hydrea|Hydroxycarbamide|Hydroxyurea
Mabthera|Rituximab
Rituxan|Rituximab
Keytruda|Pembrolizumab
Opdivo|Nivolumab
Avastin|Bevacizumab
Zoladex|Goserelin
Lupron|Leuprorelin|Leuprolide
Sandostatin|Octreotide
Genotropin|Somatropin
Norditropin|Somatropin
Epogen|Epoetin alfa
Eprex|Epoetin alfa
Aranesp|Darbepoetin alfa
Neupogen|Filgrastim
Revolade|Eltrombopag
Exjade|Deferasirox
Hemlibra|Emicizumab
Advate|Octocog alfa
NovoSeven|Eptacog alfa (activated)
Benefix|Nonacog alfa
Orkambi|Lumacaftor + Ivacaftor
Trikafta|Elexacaftor + Tezacaftor + Ivacaftor
Kalydeco|Ivacaftor
Pulmozyme|Dornase alfa
Lucentis|Ranibizumab
Eylea|Aflibercept
Xalatan|Latanoprost
Lumigan|Bimatoprost
Timoptic|Timolol
Accutane|Isotretinoin
Roaccutane|Isotretinoin
Retin-A|Tretinoin
Elidel|Pimecrolimus
Protopic|Tacrolimus
Xenical|Orlistat
K-Dur|Potassium chloride
Slow-K|Potassium chloride
Sensipar|Cinacalcet
Renvela|Sevelamer
"""

# Commonly controlled/restricted in at least some countries -> UI shows "check rules before travel".
CONTROLLED = {"Tylenol with Codeine",
    "OxyContin", "Percocet", "Vicodin", "Norco", "Panadeine", "MS Contin", "Duragesic", "Durogesic",
    "Subutex", "Suboxone", "Ultram", "Tramal", "Lyrica", "Xanax", "Valium", "Ativan", "Temesta",
    "Klonopin", "Rivotril", "Buccolam", "Ambien", "Stilnox", "Lunesta", "Imovane", "Ritalin",
    "Concerta", "Adderall", "Vyvanse", "Provigil", "Nuvigil", "Lomotil",
}
# Same brand text can mean a different formulation by country; UI must warn, never auto-trust.
AMBIGUOUS = {"Benadryl", "Mucinex", "Panadeine", "Buscopan", "Pepto-Bismol", "Plan B",
             "Dolo", "Tylenol", "Dramamine", "Dulcolax", "Flomax", "Aldactone"}
# A different medicine under the same name in another country (UK Benadryl is acrivastine or cetirizine, Italian
# Flomax is morniflumate): the app adds no generic name for these.
VARIES_BY_MARKET = {"Benadryl", "Flomax"}

entries, seen = [], set()
for line in RAW.strip().splitlines():
    parts = [p.strip() for p in line.split("|")]
    if len(parts) < 2 or not parts[0]:
        sys.exit(f"bad line: {line!r}")
    brand, inn = parts[0], parts[1]
    alt = parts[2] if len(parts) > 2 and parts[2] else None
    key = brand.lower()
    if key in seen:
        sys.exit(f"duplicate brand: {brand}")
    seen.add(key)
    e = {"brand": brand, "inn": inn}
    if alt and alt != inn:
        e["alt"] = alt
    e["combo"] = " + " in inn
    if brand in CONTROLLED:
        e["controlled"] = True
    if brand in AMBIGUOUS:
        e["ambiguous"] = True
    if brand in VARIES_BY_MARKET:
        e["variesByMarket"] = True
    entries.append(e)

if len(entries) < 250:
    sys.exit(f"only {len(entries)} entries; need >= 250")

out = {
    "schemaVersion": 1,
    "reviewStatus": "unreviewed",
    "reviewNote": "Draft. Each brand->INN row must be checked by a pharmacist against WHO INN lists and national registers before release.",
    "entries": sorted(entries, key=lambda e: e["brand"].lower()),
}
dest = pathlib.Path(__file__).resolve().parent.parent / "Packages/EmergencyCore/Sources/EmergencyCore/Resources/inn_drugs.json"
dest.write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(f"wrote {len(entries)} entries -> {dest}")
