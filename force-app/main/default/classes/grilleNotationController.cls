public with sharing class grilleNotationController {

    /**
     * Récupère les données complètes pour la grille :
     * - Documents depuis Files_to_Display__c (AO)
     * - Fournisseurs depuis Soumission__c liées au même AO
     * - Notes déjà saisies depuis Notes_JSON__c (Commission)
     */
    @AuraEnabled(cacheable=true)
    public static GrilleWrapper getGrilleData(Id commissionId) {
        try {
            // 1. Récupérer la Commission et son AO
            Commission_Ouverture__c commission = [
                SELECT Id, Name, Appel_Offres__c, Notes_JSON__c,
                       RecordType.DeveloperName,
                       Appel_Offres__r.Name,
                       Appel_Offres__r.Files_to_Display__c
                FROM Commission_Ouverture__c
                WHERE Id = :commissionId
                LIMIT 1
            ];

            if (commission.Appel_Offres__c == null) {
                throw new AuraHandledException('Aucun Appel d\'offres lié à cette Commission.');
            }

            // 2. Récupérer les Soumissions liées au même AO
            List<Soumission__c> soumissions = [
                SELECT Id, Compte_Fournisseur__c, Compte_Fournisseur__r.Name
                FROM Soumission__c
                WHERE Appel_Offres__c = :commission.Appel_Offres__c
                ORDER BY Compte_Fournisseur__r.Name ASC
            ];

            // 3. Parser le JSON des documents
            String filesJson = commission.Appel_Offres__r.Files_to_Display__c;
            if (String.isBlank(filesJson)) {
                throw new AuraHandledException('Aucun document configuré sur cet Appel d\'offres.');
            }

            Map<String, Object> parsedJson = (Map<String, Object>) JSON.deserializeUntyped(filesJson);
            List<Object> docs = (List<Object>) parsedJson.get('docs');
            if (docs == null || docs.isEmpty()) {
                throw new AuraHandledException('Aucun document trouvé dans la configuration.');
            }

            // 4. Parser les notes existantes
            // Format : { "soumissionId": { "nomDocument": note } }
            Map<String, Map<String, Decimal>> notesExistantes = parseNotesJson(commission.Notes_JSON__c);

            // 5. Construire les fournisseurs
            List<FournisseurWrapper> fournisseurs = new List<FournisseurWrapper>();
            for (Soumission__c s : soumissions) {
                FournisseurWrapper f = new FournisseurWrapper();
                f.soumissionId      = s.Id;
                f.nomFournisseur    = s.Compte_Fournisseur__r != null
                                      ? s.Compte_Fournisseur__r.Name
                                      : 'Fournisseur inconnu';
                fournisseurs.add(f);
            }

            // 6. Construire les lignes de documents
            List<DocumentWrapper> documents = new List<DocumentWrapper>();
            Integer ordre = 0;
            for (Object docObj : docs) {
                Map<String, Object> doc = (Map<String, Object>) docObj;

                DocumentWrapper d      = new DocumentWrapper();
                d.nom                  = (String) doc.get('name');
                d.dossier              = (String) doc.get('folder');
                d.description          = (String) doc.get('description');
                d.ordre                = ordre++;
                d.noteMaximale         = doc.get('Note_maximale__c') != null
                                         ? Decimal.valueOf(String.valueOf(doc.get('Note_maximale__c')))
                                         : 10;
                d.noteEliminatoire     = doc.get('Note_eliminatoire__c') != null
                                         ? Decimal.valueOf(String.valueOf(doc.get('Note_eliminatoire__c')))
                                         : null;
                d.reglesDeNotation     = (String) doc.get('Regles_de_notation__c');

                // Notes par fournisseur pour ce document
                List<NoteWrapper> notes = new List<NoteWrapper>();
                for (Soumission__c s : soumissions) {
                    NoteWrapper n    = new NoteWrapper();
                    n.soumissionId   = s.Id;
                    n.nomDocument    = d.nom;
                    // Clé unique pour le LWC : soumissionId + nomDocument
                    n.cellKey        = s.Id + '_' + d.nom;
                    n.noteSaisie     = notesExistantes.containsKey(s.Id)
                                       && notesExistantes.get(s.Id).containsKey(d.nom)
                                       ? notesExistantes.get(s.Id).get(d.nom)
                                       : null;
                    notes.add(n);
                }
                d.notes = notes;
                documents.add(d);
            }

            // 7. Construire le wrapper global
            GrilleWrapper result      = new GrilleWrapper();
            result.commissionNom      = commission.Name;
            result.appelOffresNom     = commission.Appel_Offres__r.Name;
            result.recordTypeName     = commission.RecordType != null ? commission.RecordType.DeveloperName : '';
            result.fournisseurs       = fournisseurs;
            result.documents          = documents;

            return result;

        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('Erreur : ' + e.getMessage());
        }
    }

    /**
     * Sauvegarde les notes
     * Format notesJson : { "soumissionId": { "nomDocument": note } }
     */
    @AuraEnabled
    public static void saveNotes(Id commissionId, String notesJson) {
        try {
            if (String.isBlank(notesJson)) {
                throw new AuraHandledException('Les données de notation sont vides.');
            }
            JSON.deserializeUntyped(notesJson); // validation

            Commission_Ouverture__c commission = new Commission_Ouverture__c(Id = commissionId);
            commission.Notes_JSON__c = notesJson;
            update commission;

        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('Erreur lors de la sauvegarde : ' + e.getMessage());
        }
    }

    // ─── Helpers ─────────────────────────────────────────────────────────────

    private static Map<String, Map<String, Decimal>> parseNotesJson(String notesJson) {
        Map<String, Map<String, Decimal>> result = new Map<String, Map<String, Decimal>>();
        if (String.isBlank(notesJson)) return result;
        try {
            Map<String, Object> notesParSoumission = (Map<String, Object>) JSON.deserializeUntyped(notesJson);
            for (String soumId : notesParSoumission.keySet()) {
                Map<String, Object> notesParDoc = (Map<String, Object>) notesParSoumission.get(soumId);
                Map<String, Decimal> notesDoc = new Map<String, Decimal>();
                for (String docName : notesParDoc.keySet()) {
                    notesDoc.put(docName, Decimal.valueOf(String.valueOf(notesParDoc.get(docName))));
                }
                result.put(soumId, notesDoc);
            }
        } catch (Exception e) {
            System.debug('Erreur parsing Notes_JSON__c : ' + e.getMessage());
        }
        return result;
    }

    // ─── Wrappers ─────────────────────────────────────────────────────────────

    public class GrilleWrapper {
        @AuraEnabled public String                commissionNom;
        @AuraEnabled public String                appelOffresNom;
        @AuraEnabled public String                recordTypeName;
        @AuraEnabled public List<FournisseurWrapper> fournisseurs;
        @AuraEnabled public List<DocumentWrapper>    documents;
    }

    public class FournisseurWrapper {
        @AuraEnabled public String soumissionId;
        @AuraEnabled public String nomFournisseur;
    }

    public class DocumentWrapper {
        @AuraEnabled public String         nom;
        @AuraEnabled public String         dossier;
        @AuraEnabled public String         description;
        @AuraEnabled public Integer        ordre;
        @AuraEnabled public Decimal        noteMaximale;
        @AuraEnabled public Decimal        noteEliminatoire;
        @AuraEnabled public String         reglesDeNotation;
        @AuraEnabled public List<NoteWrapper> notes;
    }

    public class NoteWrapper {
        @AuraEnabled public String  soumissionId;
        @AuraEnabled public String  nomDocument;
        @AuraEnabled public String  cellKey;
        @AuraEnabled public Decimal noteSaisie;
    }
}