/*public without sharing class ConfigurationAO_Controller {
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getMetadataStandards() {
        List<Map<String, Object>> standards = new List<Map<String, Object>>();
        for(AO_UploadFile__mdt m : [SELECT MasterLabel, Type_de_Document__c, Description__c, input_type__c, Type_de_Fichier__c, order__c
                                   FROM AO_UploadFile__mdt ORDER BY order__c ASC, MasterLabel ASC]) {
            Map<String, Object> doc = new Map<String, Object>();
            doc.put('name', m.MasterLabel);
            doc.put('folder', m.Type_de_Document__c); // Doit être 'Dossier Administratif', etc.
            doc.put('description', m.Description__c);
            doc.put('inputType', m.input_type__c != null ? m.input_type__c : 'File');
            doc.put('fileType', m.Type_de_Fichier__c != null ? m.Type_de_Fichier__c : '.pdf');
            doc.put('order', m.order__c);
            //doc.put('isStandard', true);
            standards.add(doc);
        }
        return standards;
    }

    
    @AuraEnabled(cacheable=false)
    public static String getSavedConfig(Id recordId) {
        try {
            Appel_Offres__c ao = [SELECT Files_to_Display__c FROM Appel_Offres__c WHERE Id = :recordId LIMIT 1];
            return ao.Files_to_Display__c;
        } catch (Exception e) { return null; }
    }

    @AuraEnabled
    public static String createPublicLink(Id contentDocumentId) {
        try {
            ContentVersion cv = [SELECT Id, Title FROM ContentVersion WHERE ContentDocumentId = :contentDocumentId AND IsLatest = true LIMIT 1];
            
            ContentDistribution cd = new ContentDistribution();
            cd.Name = cv.Title;
            cd.ContentVersionId = cv.Id;
            cd.PreferencesAllowViewInBrowser = true;
            cd.PreferencesLinkLatestVersion = true;
            cd.PreferencesNotifyOnVisit = false;
            cd.PreferencesPasswordRequired = false;
            insert cd;

            return [SELECT ContentDownloadUrl FROM ContentDistribution WHERE Id = :cd.Id].ContentDownloadUrl;
        } catch (Exception e) {
            throw new AuraHandledException('Erreur lien public: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void saveConfig(Id recordId, String jsonConfig) {
        try {
            
            Appel_Offres__c ao = new Appel_Offres__c(Id = recordId, Files_to_Display__c = jsonConfig);
            update ao;
        } catch (Exception e) {
            throw new AuraHandledException('Erreur Salesforce : ' + e.getMessage());
        }
    }
}*/
public without sharing class ConfigurationAO_Controller {

    // ============================================================
    // METADATA STANDARDS
    // ============================================================
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getMetadataStandards() {
        List<Map<String, Object>> standards = new List<Map<String, Object>>();
        for (AO_UploadFile__mdt m : [
            SELECT MasterLabel, Type_de_Document__c, Description__c,
                   input_type__c, Type_de_Fichier__c, order__c
            FROM AO_UploadFile__mdt
            ORDER BY order__c ASC, MasterLabel ASC
        ]) {
            Map<String, Object> doc = new Map<String, Object>();
            doc.put('name',        m.MasterLabel);
            doc.put('folder',      m.Type_de_Document__c);
            doc.put('description', m.Description__c);
            doc.put('inputType',   m.input_type__c  != null ? m.input_type__c  : 'File');
            doc.put('fileType',    m.Type_de_Fichier__c != null ? m.Type_de_Fichier__c : '.pdf');
            doc.put('order',       m.order__c);
            standards.add(doc);
        }
        return standards;
    }

    // ============================================================
    // LECTURE CONFIG BRUTE (utilisée par le composant de config)
    // ============================================================
    @AuraEnabled(cacheable=false)
    public static String getSavedConfig(Id recordId) {
        try {
            Appel_Offres__c ao = [
                SELECT Files_to_Display__c
                FROM Appel_Offres__c
                WHERE Id = :recordId
                LIMIT 1
            ];
            return ao.Files_to_Display__c;
        } catch (Exception e) {
            return null;
        }
    }

    // ============================================================
    // LECTURE CONFIG STRUCTURÉE ET NUMÉROTÉE (pour la soumission)
    // Retourne : List<FolderResult>
    //   FolderResult {
    //     folderNum       : Integer          ex: 1
    //     folderName      : String           ex: 'Dossier Administratif'
    //     displayName     : String           ex: '1. Dossier Administratif'
    //     sections        : List<SectionResult>
    //   }
    //   SectionResult {
    //     sectionId       : String           ex: 'sect_1234' | 'no-section'
    //     sectionNum      : String           ex: '1.1' | ''
    //     sectionName     : String           ex: 'Offre Financière' | ''
    //     isNamedSection  : Boolean
    //     params          : List<ParamResult>
    //   }
    //   ParamResult {
    //     name            : String
    //     description     : String
    //     inputType       : String           'File' | 'String' | 'Checkbox'
    //     fileType        : String           '.pdf' | '.xlsx' | '.csv' | ''
    //     isStandard      : Boolean
    //     displayOrder    : String           ex: '1.1.2'
    //     templateId      : String
    //     templateName    : String
    //     templateUrl     : String
    //   }
    // ============================================================
    @AuraEnabled(cacheable=false)
    public static List<Map<String, Object>> getStructuredConfig(Id recordId) {
        try {
            Appel_Offres__c ao = [
                SELECT Files_to_Display__c
                FROM Appel_Offres__c
                WHERE Id = :recordId
                LIMIT 1
            ];

            if (String.isBlank(ao.Files_to_Display__c)) {
                return new List<Map<String, Object>>();
            }

            // Parse JSON
            Map<String, Object> root = (Map<String, Object>) JSON.deserializeUntyped(ao.Files_to_Display__c);

            List<Object> rawDocs     = new List<Object>();
            Map<String, Object> rawSections = new Map<String, Object>();

            // Rétrocompatibilité : ancien format = tableau simple
            if (ao.Files_to_Display__c.trim().startsWith('[')) {
                rawDocs = (List<Object>) JSON.deserializeUntyped(ao.Files_to_Display__c);
            } else {
                rawDocs     = (List<Object>)     root.get('docs');
                rawSections = root.get('sections') != null
                    ? (Map<String, Object>) root.get('sections')
                    : new Map<String, Object>();
            }

            // ---------------------------------------------------
            // 1. Reconstituer la liste des docs avec leurs champs
            // ---------------------------------------------------
            List<Map<String, Object>> docs = new List<Map<String, Object>>();
            for (Object o : rawDocs) {
                docs.add((Map<String, Object>) o);
            }

            // ---------------------------------------------------
            // 2. Déterminer l'ordre des dossiers (catégories actives)
            // ---------------------------------------------------
            List<String> categoryOrder = new List<String>{
                'Dossier Administratif',
                'Dossier Technique',
                'Dossier Financier',
                'Dossier Complémentaire'
            };

            // Quelles catégories ont au moins un doc ?
            Set<String> activeFolders = new Set<String>();
            for (Map<String, Object> doc : docs) {
                activeFolders.add((String) doc.get('folder'));
            }

            // Map folder → numéro
            Map<String, Integer> folderNums = new Map<String, Integer>();
            Integer fNum = 1;
            for (String cat : categoryOrder) {
                if (activeFolders.contains(cat)) {
                    folderNums.put(cat, fNum++);
                }
            }

            // ---------------------------------------------------
            // 3. Pour chaque dossier actif, construire la structure
            // ---------------------------------------------------
            List<Map<String, Object>> result = new List<Map<String, Object>>();

            for (String folderName : categoryOrder) {
                if (!activeFolders.contains(folderName)) continue;

                Integer folderNum = folderNums.get(folderName);

                // Docs de ce dossier
                List<Map<String, Object>> folderDocs = new List<Map<String, Object>>();
                for (Map<String, Object> doc : docs) {
                    if (folderName.equals((String) doc.get('folder'))) {
                        folderDocs.add(doc);
                    }
                }

                // Sections de ce dossier (depuis rawSections)
                List<Map<String, Object>> sectionList = new List<Map<String, Object>>();
                if (rawSections.containsKey(folderName)) {
                    List<Object> rawSectList = (List<Object>) rawSections.get(folderName);
                    for (Object so : rawSectList) {
                        sectionList.add((Map<String, Object>) so);
                    }
                    // Trier par order
                    sectionList = sortByOrder(sectionList);
                }

                // Sections nommées → construire les SectionResult
                // IMPORTANT : slotIdx est un compteur SEQUENTIEL unique pour tout le dossier
                // (params sans section + sections nommées partagent la même séquence 1.1, 1.2, 1.3...)
                List<Map<String, Object>> sectionsResult = new List<Map<String, Object>>();
                Integer slotIdx = 1; // compteur séquentiel global du dossier

                // a) Identifier docs sans section (pas de sectionId connu)
                Set<String> knownSectIds = new Set<String>();
                for (Map<String, Object> s : sectionList) {
                    knownSectIds.add((String) s.get('id'));
                }

                List<Map<String, Object>> noSectDocs = new List<Map<String, Object>>();
                for (Map<String, Object> doc : folderDocs) {
                    String sectId = (String) doc.get('sectionId');
                    if (String.isBlank(sectId) || !knownSectIds.contains(sectId)) {
                        noSectDocs.add(doc);
                    }
                }
                noSectDocs = sortByOrder(noSectDocs);

                // a) Params sans section : chacun occupe un slot numéroté (1.1, 1.2...)
                if (!noSectDocs.isEmpty()) {
                    Map<String, Object> noSectResult = new Map<String, Object>();
                    noSectResult.put('sectionId',      'no-section');
                    noSectResult.put('sectionNum',     '');
                    noSectResult.put('sectionName',    '');
                    noSectResult.put('isNamedSection', false);

                    List<Map<String, Object>> params = new List<Map<String, Object>>();
                    for (Map<String, Object> doc : noSectDocs) {
                        String displayOrder = folderNum + '.' + slotIdx;
                        params.add(buildParamResult(doc, displayOrder));
                        slotIdx++; // chaque param sans section consomme un slot
                    }
                    noSectResult.put('params', params);
                    sectionsResult.add(noSectResult);
                }

                // b) Sections nommées : chacune occupe le slot suivant (suite de slotIdx)
                for (Map<String, Object> sect : sectionList) {
                    String sectId   = (String) sect.get('id');
                    String sectName = (String) sect.get('name');
                    String sectNum  = folderNum + '.' + slotIdx; // slot courant pour cette section

                    List<Map<String, Object>> sectDocs = new List<Map<String, Object>>();
                    for (Map<String, Object> doc : folderDocs) {
                        if (sectId.equals((String) doc.get('sectionId'))) {
                            sectDocs.add(doc);
                        }
                    }
                    sectDocs = sortByOrder(sectDocs);

                    Map<String, Object> sectResult = new Map<String, Object>();
                    sectResult.put('sectionId',      sectId);
                    sectResult.put('sectionNum',     sectNum);
                    sectResult.put('sectionName',    sectName);
                    sectResult.put('isNamedSection', true);

                    List<Map<String, Object>> params = new List<Map<String, Object>>();
                    Integer pIdx = 1;
                    for (Map<String, Object> doc : sectDocs) {
                        String displayOrder = sectNum + '.' + pIdx;
                        params.add(buildParamResult(doc, displayOrder));
                        pIdx++;
                    }
                    sectResult.put('params', params);
                    sectionsResult.add(sectResult);
                    slotIdx++; // la section consomme un slot dans la séquence du dossier
                }

                // Construire le FolderResult
                Map<String, Object> folderResult = new Map<String, Object>();
                folderResult.put('folderNum',   folderNum);
                folderResult.put('folderName',  folderName);
                folderResult.put('displayName', folderNum + '. ' + folderName);
                folderResult.put('sections',    sectionsResult);
                result.add(folderResult);
            }

            return result;

        } catch (Exception e) {
            throw new AuraHandledException('Erreur getStructuredConfig : ' + e.getMessage());
        }
    }

    // ============================================================
    // CRÉATION LIEN PUBLIC
    // ============================================================
    @AuraEnabled
    public static String createPublicLink(Id contentDocumentId) {
        try {
            ContentVersion cv = [
                SELECT Id, Title
                FROM ContentVersion
                WHERE ContentDocumentId = :contentDocumentId
                  AND IsLatest = true
                LIMIT 1
            ];

            ContentDistribution cd = new ContentDistribution();
            cd.Name                         = cv.Title;
            cd.ContentVersionId             = cv.Id;
            cd.PreferencesAllowViewInBrowser = true;
            cd.PreferencesLinkLatestVersion  = true;
            cd.PreferencesNotifyOnVisit      = false;
            cd.PreferencesPasswordRequired   = false;
            insert cd;

            return [
                SELECT ContentDownloadUrl
                FROM ContentDistribution
                WHERE Id = :cd.Id
            ].ContentDownloadUrl;

        } catch (Exception e) {
            throw new AuraHandledException('Erreur lien public: ' + e.getMessage());
        }
    }

    // ============================================================
    // SAUVEGARDE CONFIG
    // ============================================================
    @AuraEnabled
    public static void saveConfig(Id recordId, String jsonConfig) {
        try {
            Appel_Offres__c ao = new Appel_Offres__c(
                Id = recordId,
                Files_to_Display__c = jsonConfig
            );
            update ao;
        } catch (Exception e) {
            throw new AuraHandledException('Erreur Salesforce : ' + e.getMessage());
        }
    }

    // ============================================================
    // HELPERS PRIVÉS
    // ============================================================

    /** Construit un ParamResult à partir d'un doc brut */
    private static Map<String, Object> buildParamResult(Map<String, Object> doc, String displayOrder) {
        Map<String, Object> p = new Map<String, Object>();
        p.put('name',         doc.get('name'));
        p.put('description',  doc.get('description'));
        p.put('inputType',    doc.get('inputType') != null ? doc.get('inputType') : 'File');
        p.put('fileType',     doc.get('fileType')  != null ? doc.get('fileType')  : '');
        p.put('isStandard',   doc.get('isStandard') != null ? doc.get('isStandard') : false);
        p.put('displayOrder', displayOrder);
        p.put('templateId',   doc.get('templateId'));
        p.put('templateName', doc.get('templateName'));
        p.put('templateUrl',  doc.get('templateUrl'));
        // Sous-champs pour les paramètres de type String
        p.put('subFields',    doc.get('subFields') != null ? doc.get('subFields') : new List<Object>());
        return p;
    }

    /**
     * Tri par champ 'order' (Decimal ou Integer dans la Map Apex).
     * Tri à bulles simple — suffisant pour des listes courtes de configs AO.
     */
    private static List<Map<String, Object>> sortByOrder(List<Map<String, Object>> items) {
        List<Map<String, Object>> sorted = new List<Map<String, Object>>(items);
        Integer n = sorted.size();
        for (Integer i = 0; i < n - 1; i++) {
            for (Integer j = 0; j < n - i - 1; j++) {
                Decimal orderA = getOrder(sorted[j]);
                Decimal orderB = getOrder(sorted[j + 1]);
                if (orderA > orderB) {
                    Map<String, Object> tmp = sorted[j];
                    sorted[j]     = sorted[j + 1];
                    sorted[j + 1] = tmp;
                }
            }
        }
        return sorted;
    }

    private static Decimal getOrder(Map<String, Object> item) {
        Object o = item.get('order');
        if (o == null) return 999;
        if (o instanceof Decimal) return (Decimal) o;
        if (o instanceof Integer) return Decimal.valueOf((Integer) o);
        try { return Decimal.valueOf(String.valueOf(o)); } catch (Exception e) { return 999; }
    }
}