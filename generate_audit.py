import os
import re

base_dir = r"c:\Users\zikos\OneDrive\Desktop\SI Achat\force-app\main\default"
classes_dir = os.path.join(base_dir, "classes")
lwc_dir = os.path.join(base_dir, "lwc")

classes = set()
if os.path.exists(classes_dir):
    for f in os.listdir(classes_dir):
        if f.endswith(".cls"):
            classes.add(f.replace(".cls", ""))

lwcs = set()
if os.path.exists(lwc_dir):
    for f in os.listdir(lwc_dir):
        if os.path.isdir(os.path.join(lwc_dir, f)):
            lwcs.add(f)

# Dictionaries to store dependencies
lwc_to_apex = {lwc: set() for lwc in lwcs}
lwc_to_lwc = {lwc: set() for lwc in lwcs}

apex_regex = re.compile(r"@salesforce/apex/(\w+)")
lwc_regex = re.compile(r"<c-([\w-]+)")

if os.path.exists(lwc_dir):
    for lwc in lwcs:
        lwc_path = os.path.join(lwc_dir, lwc)
        for f in os.listdir(lwc_path):
            file_path = os.path.join(lwc_path, f)
            if not os.path.isfile(file_path): continue
            
            try:
                with open(file_path, "r", encoding="utf-8") as file:
                    content = file.read()
                    if f.endswith(".js"):
                        matches = apex_regex.findall(content)
                        for match in matches:
                            # Usually imported as ClassName.methodName
                            class_name = match.split('.')[0]
                            lwc_to_apex[lwc].add(class_name)
                    elif f.endswith(".html"):
                        matches = lwc_regex.findall(content)
                        for match in matches:
                            # Convert kebab-case to camelCase for LWC name
                            parts = match.split('-')
                            camel_case = parts[0] + ''.join(word.capitalize() for word in parts[1:])
                            lwc_to_lwc[lwc].add(camel_case)
            except Exception as e:
                pass

# Generate MAPPING.md
with open("MAPPING.md", "w", encoding="utf-8") as f:
    f.write("# Audit du Projet Salesforce\n\n")
    f.write("Ce fichier présente le mapping pour le nouveau nommage professionnel des classes Apex et des composants LWC.\n\n")
    f.write("| Ancien nom | Nouveau nom | Type | Dépendances détectées |\n")
    f.write("| --- | --- | --- | --- |\n")
    
    # Apex Classes
    count = 1
    for cls in sorted(classes):
        new_name = f"AC-{count:03d}"
        deps = []
        if cls.endswith("Test"):
            deps.append(cls.replace("Test", ""))
        deps_str = ", ".join(deps)
        f.write(f"| {cls} | {new_name} | Apex Class | {deps_str} |\n")
        count += 1
        
    # LWC
    count = 1
    for lwc in sorted(lwcs):
        new_name = f"LWC-{count:03d}"
        apex_deps = list(lwc_to_apex.get(lwc, []))
        lwc_deps = list(lwc_to_lwc.get(lwc, []))
        all_deps = apex_deps + lwc_deps
        deps_str = ", ".join(all_deps) if all_deps else "Aucune dépendance externe"
        f.write(f"| {lwc} | {new_name} | LWC Component | {deps_str} |\n")
        count += 1

print("Audit terminé. Consultez MAPPING.md.")