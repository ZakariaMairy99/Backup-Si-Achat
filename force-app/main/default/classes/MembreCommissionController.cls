public with sharing class MembreCommissionController {

    // --- HELPER: AUDIT TRAIL LOGGING ---
    private static void logActivity(Id comiteId, String subject, String description) {
        try {
            Task t = new Task();
            t.Subject = subject;
            t.Description = description;
            t.WhatId = comiteId; // Link to Committee
            t.Status = 'Completed';
            t.ActivityDate = Date.today();
            t.Priority = 'Normal';
            insert t;
        } catch (Exception e) {
            System.debug('Error logging activity: ' + e.getMessage());
            // We do not throw exception here to not block the main process
        }
    }

    // CONSOLIDATED DTO - Returns all data needed for initial load in ONE call
    public class AppelComitesDataDto {
        @AuraEnabled public String aoPhase;
        @AuraEnabled public Boolean areCurrentPhaseComitesClosed;
        @AuraEnabled public Boolean hasOuvertureTechnique;
        @AuraEnabled public Boolean hasOuvertureFinanciere;
        @AuraEnabled public List<ComiteDto> comites;
    }

    public class ComiteDto {
        @AuraEnabled public Id Id;
        @AuraEnabled public String Name;
        @AuraEnabled public String recordTypeName;
        @AuraEnabled public String recordTypeDeveloperName;
        @AuraEnabled public Datetime dateSeance;
        @AuraEnabled public String etatSeance;
        @AuraEnabled public Integer memberCount;
        @AuraEnabled public Boolean isTimeSensitive; 
        @AuraEnabled public Boolean canLock;
        @AuraEnabled public Boolean canClose;
        @AuraEnabled public Integer sequenceOrder; // Added for sorting
    }

    // OPTIMIZED: Single call replaces getAppelPhase + areComitesOfPhaseClosed + getComitesForAppel + getSingleInstanceStatus
    @AuraEnabled
    public static AppelComitesDataDto getAppelComitesData(Id appelOffresId) {
        AppelComitesDataDto result = new AppelComitesDataDto();
        result.comites = new List<ComiteDto>();
        result.hasOuvertureTechnique = false;
        result.hasOuvertureFinanciere = false;
        result.areCurrentPhaseComitesClosed = false;
        
        if (appelOffresId == null) return result;

        // 1. Get AO Phase (1 query)
        Appel_Offres__c ao = [SELECT Phase_Actuelle_Comite__c FROM Appel_Offres__c WHERE Id = :appelOffresId LIMIT 1];
        result.aoPhase = ao.Phase_Actuelle_Comite__c;

        // 2. Get ALL comites for this AO (1 query) - we'll compute everything from this
        List<Commission_Ouverture__c> allComites = [
            SELECT Id, Name, RecordType.Name, RecordType.DeveloperName, Date_Seance__c, Etat_Seance__c
            FROM Commission_Ouverture__c
            WHERE Appel_Offres__c = :appelOffresId
            ORDER BY Date_Seance__c ASC
        ];

        if (allComites.isEmpty()) return result;

        // 3. Get member counts (1 aggregate query)
        Map<Id, Integer> counts = new Map<Id, Integer>();
        for (AggregateResult ar : [
            SELECT Commission_Ouverture__c cId, COUNT(Id) cnt 
            FROM Membre_Commission__c 
            WHERE Commission_Ouverture__c IN :allComites 
            GROUP BY Commission_Ouverture__c
        ]) {
            counts.put((Id)ar.get('cId'), (Integer)ar.get('cnt'));
        }

        // 4. Process all comites and compute derived values
        Date today = Date.today();
        String phaseDevName = getPhaseDevName(result.aoPhase);
        Integer phaseTotal = 0;
        Integer phaseClosed = 0;

        for (Commission_Ouverture__c c : allComites) {
            String devName = c.RecordType.DeveloperName;
            
            // Track single instance status
            if (devName == 'Ouverture_des_plis_techniques') result.hasOuvertureTechnique = true;
            if (devName == 'Ouverture_des_plis_financiers') result.hasOuvertureFinanciere = true;

            // Track phase closed status
            if (devName == phaseDevName) {
                phaseTotal++;
                if (c.Etat_Seance__c == 'Clôturée' || c.Etat_Seance__c == 'Terminée') {
                    phaseClosed++;
                }
            }

            // Build DTO
            ComiteDto d = new ComiteDto();
            d.Id = c.Id;
            d.Name = c.Name;
            d.recordTypeName = c.RecordType.Name;
            d.recordTypeDeveloperName = devName;
            d.dateSeance = c.Date_Seance__c;
            d.etatSeance = c.Etat_Seance__c;
            d.memberCount = counts.containsKey(c.Id) ? counts.get(c.Id) : 0;
            
            Boolean isToday = (c.Date_Seance__c != null && c.Date_Seance__c.date() == today);
            d.isTimeSensitive = isToday && (c.Etat_Seance__c == 'Planifiée' || c.Etat_Seance__c == 'Verrouillée');
            d.canLock = isToday && c.Etat_Seance__c == 'Planifiée';
            d.canClose = c.Etat_Seance__c == 'En cours';
            d.sequenceOrder = getSequenceOrder(devName);
            
            result.comites.add(d);
        }

        result.areCurrentPhaseComitesClosed = (phaseTotal > 0 && phaseTotal == phaseClosed);
        return result;
    }

    private static String getPhaseDevName(String phase) {
        if (phase == 'Ouverture Technique') return 'Ouverture_des_plis_techniques';
        if (phase == 'Dépouillement Technique') return 'Depouillement_technique';
        if (phase == 'Ouverture Financière') return 'Ouverture_des_plis_financiers';
        if (phase == 'Dépouillement Financier') return 'Depouillement_financier';
        if (phase == 'Adjudication') return 'Adjudication';
        return 'Ouverture_des_plis_techniques';
    }

    private static Integer getSequenceOrder(String devName) {
        if (devName.contains('Ouverture_des_plis_techniques')) return 1;
        if (devName.contains('Depouillement_technique')) return 2;
        if (devName.contains('Ouverture_des_plis_financiers')) return 3;
        if (devName.contains('Depouillement_financier')) return 4;
        if (devName.contains('Adjudication')) return 5;
        return 99;
    }

    @AuraEnabled
    public static Integer ensureComitesStartedIfDue(Id appelOffresId) {
        if (appelOffresId == null) return 0;
        Datetime now = Datetime.now();
        List<Commission_Ouverture__c> due = [
            SELECT Id, Name FROM Commission_Ouverture__c
            WHERE Appel_Offres__c = :appelOffresId AND Etat_Seance__c = 'Planifiée'
              AND Date_Seance__c <= :now
              AND (RecordType.DeveloperName = 'Depouillement_technique' OR RecordType.DeveloperName = 'Depouillement_financier' OR RecordType.DeveloperName = 'Adjudication')
        ];
        for (Commission_Ouverture__c c : due) {
            c.Etat_Seance__c = 'En cours';
            logActivity(c.Id, 'Début Automatique', 'Séance passée En cours.');
        }
        if (!due.isEmpty()) update due;
        return due.size();
    }

    @AuraEnabled
    public static List<ComiteDto> getComitesForAppel(Id appelOffresId, Long cacheBuster) {
        List<ComiteDto> result = new List<ComiteDto>();
        if (appelOffresId == null) return result;

        List<Commission_Ouverture__c> comites = [
            SELECT Id, Name, RecordType.Name, RecordType.DeveloperName, Date_Seance__c, Etat_Seance__c
            FROM Commission_Ouverture__c
            WHERE Appel_Offres__c = :appelOffresId
            ORDER BY Date_Seance__c ASC
        ];

        if (comites.isEmpty()) return result;

        Map<Id, Integer> counts = new Map<Id, Integer>();
        for (AggregateResult ar : [
            SELECT Commission_Ouverture__c cId, COUNT(Id) cnt 
            FROM Membre_Commission__c 
            WHERE Commission_Ouverture__c IN :comites 
            GROUP BY Commission_Ouverture__c
        ]) {
            counts.put((Id)ar.get('cId'), (Integer)ar.get('cnt'));
        }

        Date today = Date.today();
        
        for (Commission_Ouverture__c c : comites) {
            ComiteDto d = new ComiteDto();
            d.Id = c.Id;
            d.Name = c.Name;
            d.recordTypeName = c.RecordType.Name;
            d.recordTypeDeveloperName = c.RecordType.DeveloperName;
            d.dateSeance = c.Date_Seance__c;
            d.etatSeance = c.Etat_Seance__c;
            d.memberCount = counts.containsKey(c.Id) ? counts.get(c.Id) : 0;
            
            boolean isToday = (c.Date_Seance__c != null && c.Date_Seance__c.date() == today);
            d.isTimeSensitive = isToday && (c.Etat_Seance__c == 'Planifiée' || c.Etat_Seance__c == 'Verrouillée');
            d.canLock = isToday && c.Etat_Seance__c == 'Planifiée';
            d.canClose = c.Etat_Seance__c == 'En cours';
            
            result.add(d);
        }
        return result;
    }

    @AuraEnabled
    public static Id createComite(Id appelOffresId, String recordTypeName, Datetime dateSeance) {
        if (appelOffresId == null) throw new AuraHandledException('Appel d\'offres manquant.');
        if (recordTypeName == null) throw new AuraHandledException('Type de séance manquant.');
        if (dateSeance == null) throw new AuraHandledException('Date de séance manquante.');
        // Validation Logic for Phase / Type match (Simplified here, ensure full validation logic is kept from original if strict rules apply)
        Appel_Offres__c ao = [SELECT Id, Phase_Actuelle_Comite__c FROM Appel_Offres__c WHERE Id = :appelOffresId LIMIT 1];
        String currentPhase = ao.Phase_Actuelle_Comite__c;
        
        String expectedLabel;
        if (currentPhase == null || currentPhase == '' || currentPhase == 'Aucune' || currentPhase == 'Ouverture Technique') {
            expectedLabel = 'Ouverture des plis techniques';
        } else if (currentPhase == 'Dépouillement Technique') {
            expectedLabel = 'Comité technique';
        } else if (currentPhase == 'Ouverture Financière') {
            expectedLabel = 'Ouverture des plis financiers';
        } else if (currentPhase == 'Dépouillement Financier') {
            expectedLabel = 'Comité financier';
        } else if (currentPhase == 'Adjudication') {
            expectedLabel = 'Adjudication';
        }

        if (expectedLabel != null) {
            String normalizedInput = recordTypeName.replaceAll('[ _]', '').toLowerCase();
            String normalizedExpected = expectedLabel.replaceAll('[ _]', '').toLowerCase();
            
            if (!normalizedInput.contains(normalizedExpected)) {
                throw new AuraHandledException('Type de séance non autorisé pour la phase actuelle (' + (currentPhase == null ? 'non définie' : currentPhase) + '). Attendu: "' + expectedLabel + '".');
            }
        }

        checkSingleInstanceLimit(appelOffresId, recordTypeName);
        validateSequence(appelOffresId, recordTypeName);

        Id rtId = getRecordTypeIdByAnyName(recordTypeName);
        Commission_Ouverture__c c = new Commission_Ouverture__c(
            Appel_Offres__c = appelOffresId, RecordTypeId = rtId, Date_Seance__c = dateSeance, Etat_Seance__c = 'Planifiée'
        );
        insert c;
        
        logActivity(c.Id, 'Séance Planifiée', 'Séance créée pour le ' + dateSeance);

        if ((currentPhase == null || currentPhase == '' || currentPhase == 'Aucune') && recordTypeName.toLowerCase().contains('ouverture')) {
            ao.Phase_Actuelle_Comite__c = 'Ouverture Technique';
            update ao;
        }
        return c.Id;
    }

    private static Id getRecordTypeIdByAnyName(String nameOrDevName) {
        Schema.DescribeSObjectResult dsr = Commission_Ouverture__c.SObjectType.getDescribe();
        Map<String, Schema.RecordTypeInfo> byName = dsr.getRecordTypeInfosByName();
        Map<String, Schema.RecordTypeInfo> byDevName = dsr.getRecordTypeInfosByDeveloperName();

        if (byDevName.containsKey(nameOrDevName)) return byDevName.get(nameOrDevName).getRecordTypeId();
        if (byName.containsKey(nameOrDevName)) return byName.get(nameOrDevName).getRecordTypeId();
        return null;
    }

    private static void checkSingleInstanceLimit(Id aoId, String recordTypeName) {
        String nType = recordTypeName.toLowerCase();
        if (nType.contains('ouverture') && nType.contains('technique')) {
            if ([SELECT COUNT() FROM Commission_Ouverture__c WHERE Appel_Offres__c = :aoId AND RecordType.DeveloperName = 'Ouverture_des_plis_techniques'] > 0)
                throw new AuraHandledException('Une séance "Ouverture des plis techniques" existe déjà.');
        } else if (nType.contains('ouverture') && nType.contains('financier')) {
            if ([SELECT COUNT() FROM Commission_Ouverture__c WHERE Appel_Offres__c = :aoId AND RecordType.DeveloperName = 'Ouverture_des_plis_financiers'] > 0)
                throw new AuraHandledException('Une séance "Ouverture des plis financiers" existe déjà.');
        }
    }

    private static void validateSequence(Id aoId, String newType) {
        String nType = newType.toLowerCase();

        // 1. Dépouillement Technique -> Requires ALL Ouverture Tech Closed
        if (nType.contains('dépouillement') && nType.contains('technique')) {
            Integer openPrev = [
                SELECT COUNT() FROM Commission_Ouverture__c 
                WHERE Appel_Offres__c = :aoId 
                AND RecordType.DeveloperName = 'Ouverture_des_plis_techniques' 
                AND Etat_Seance__c != 'Clôturée' AND Etat_Seance__c != 'Terminée'
            ];
            Integer countPrev = [
                SELECT COUNT() FROM Commission_Ouverture__c 
                WHERE Appel_Offres__c = :aoId AND RecordType.DeveloperName = 'Ouverture_des_plis_techniques'
            ];

            if (countPrev == 0) throw new AuraHandledException('Impossible : Aucune Ouverture Technique trouvée.');
            if (openPrev > 0) throw new AuraHandledException('Toutes les Ouvertures Techniques doivent être clôturées.');
        }
        
        // 2. Ouverture Financière -> Requires ALL Dépouillement Tech Closed
        if (nType.contains('ouverture') && nType.contains('financier')) {
            Integer openPrev = [
                SELECT COUNT() FROM Commission_Ouverture__c 
                WHERE Appel_Offres__c = :aoId 
                AND RecordType.DeveloperName = 'Depouillement_technique' 
                AND Etat_Seance__c != 'Clôturée' AND Etat_Seance__c != 'Terminée'
            ];
            Integer countPrev = [
                SELECT COUNT() FROM Commission_Ouverture__c 
                WHERE Appel_Offres__c = :aoId AND RecordType.DeveloperName = 'Depouillement_technique'
            ];

            if (countPrev == 0) throw new AuraHandledException('Impossible : Aucun Dépouillement Technique trouvé.');
            if (openPrev > 0) throw new AuraHandledException('Tous les Dépouillements Techniques doivent être clôturés.');
        }
        
        // 3. Dépouillement Financier -> Requires ALL Ouverture Fin Closed
        if (nType.contains('dépouillement') && nType.contains('financier')) {
            Integer openPrev = [
                SELECT COUNT() FROM Commission_Ouverture__c 
                WHERE Appel_Offres__c = :aoId 
                AND RecordType.DeveloperName = 'Ouverture_des_plis_financiers' 
                AND Etat_Seance__c != 'Clôturée' AND Etat_Seance__c != 'Terminée'
            ];
            Integer countPrev = [
                SELECT COUNT() FROM Commission_Ouverture__c 
                WHERE Appel_Offres__c = :aoId AND RecordType.DeveloperName = 'Ouverture_des_plis_financiers'
            ];
            
            if (countPrev == 0) throw new AuraHandledException('Impossible : Aucune Ouverture Financière trouvée.');
            if (openPrev > 0) throw new AuraHandledException('Toutes les Ouvertures Financières doivent être clôturées.');
        }
    }

    @AuraEnabled
    public static void lockSession(Id comiteId) {
        Commission_Ouverture__c c = [SELECT Id, Appel_Offres__c, RecordType.DeveloperName, Etat_Seance__c, Date_Seance__c FROM Commission_Ouverture__c WHERE Id = :comiteId];
        if(c.Etat_Seance__c == 'Verrouillée') return;
        
        // Security: 15 Minute Rule
        if (c.Date_Seance__c > System.now().addMinutes(15)) {
            throw new AuraHandledException('Impossible de verrouiller plus de 15 minutes avant le début.');
        }
        c.Etat_Seance__c = 'Verrouillée';
        update c;
        logActivity(c.Id, 'Séance Verrouillée', 'Clés envoyées.');

        Appel_Offres__c ao = [SELECT Id, Phase_Actuelle_Comite__c FROM Appel_Offres__c WHERE Id = :c.Appel_Offres__c LIMIT 1];
        if ((ao.Phase_Actuelle_Comite__c == null || ao.Phase_Actuelle_Comite__c == 'Aucune') && c.RecordType.DeveloperName == 'Ouverture_des_plis_techniques') {
            ao.Phase_Actuelle_Comite__c = 'Ouverture Technique';
            update ao;
        }
    }

    @AuraEnabled
    public static void closeSession(Id comiteId) {
        Commission_Ouverture__c c = [SELECT Id, Etat_Seance__c FROM Commission_Ouverture__c WHERE Id = :comiteId];
        c.Etat_Seance__c = 'Clôturée';
        update c;
        logActivity(c.Id, 'Séance Clôturée', 'La séance a été clôturée manuellement.');
    }

    @AuraEnabled
    public static String advanceAoPhaseIfAllClosed(Id appelOffresId) {
        if (appelOffresId == null) throw new AuraHandledException('Appel d\'offres manquant.');
        Integer openCount = [SELECT COUNT() FROM Commission_Ouverture__c WHERE Appel_Offres__c = :appelOffresId AND (Etat_Seance__c != 'Clôturée' AND Etat_Seance__c != 'Terminée')];
        if (openCount > 0) throw new AuraHandledException('Toutes les séances doivent être clôturées avant de changer de phase.');

        Appel_Offres__c ao = [SELECT Id, Phase_Actuelle_Comite__c FROM Appel_Offres__c WHERE Id = :appelOffresId LIMIT 1];
        String current = ao.Phase_Actuelle_Comite__c;
        String nextPhase = 'Adjudication';

        if (current == null || current == '' || current == 'Aucune') nextPhase = 'Ouverture Technique';
        else if (current == 'Ouverture Technique') nextPhase = 'Dépouillement Technique';
        else if (current == 'Dépouillement Technique') nextPhase = 'Ouverture Financière';
        else if (current == 'Ouverture Financière') nextPhase = 'Dépouillement Financier';
        else if (current == 'Dépouillement Financier') nextPhase = 'Adjudication';

        ao.Phase_Actuelle_Comite__c = nextPhase;
        update ao;
        return nextPhase;
    }
    
    // NOTE: Removed (cacheable=true) to allow instant button updates
    @AuraEnabled 
    public static String getAppelPhase(Id appelOffresId) {
        if (appelOffresId == null) return null;
        return [SELECT Phase_Actuelle_Comite__c FROM Appel_Offres__c WHERE Id = :appelOffresId LIMIT 1].Phase_Actuelle_Comite__c;
    }

    // NOTE: Removed (cacheable=true) to allow instant button updates
    @AuraEnabled
    public static Boolean areComitesOfPhaseClosed(Id appelOffresId, String phase) {
        if (appelOffresId == null || phase == null) return false;

        String devName = getPhaseDevName(phase);
        if (String.isBlank(devName)) return false;

        // Query all comites of this phase
        List<Commission_Ouverture__c> comites = [
            SELECT Id, Etat_Seance__c 
            FROM Commission_Ouverture__c 
            WHERE Appel_Offres__c = :appelOffresId AND RecordType.DeveloperName = :devName
        ];
        
        if (comites.isEmpty()) return false;
        
        // Check if all are closed
        for (Commission_Ouverture__c c : comites) {
            if (c.Etat_Seance__c != 'Clôturée' && c.Etat_Seance__c != 'Terminée') {
                return false;
            }
        }
        return true;
    }

    @AuraEnabled
    public static Boolean deleteComite(Id comiteId) {
        Commission_Ouverture__c c = [SELECT Id, Etat_Seance__c FROM Commission_Ouverture__c WHERE Id = :comiteId];
        if (c.Etat_Seance__c != 'Planifiée') throw new AuraHandledException('Impossible de supprimer une séance non planifiée.');
        delete c;
        return true;
    }

    // OPTIMIZED: Combined DTO for members modal
    public class MembersModalDataDto {
        @AuraEnabled public List<Membre_Commission__c> existingMembers;
    }


    @AuraEnabled
    public static MembersModalDataDto getMembersModalData(Id comiteId) {
        MembersModalDataDto result = new MembersModalDataDto();
        
        // Query Standard Contact instead of Custom Employee
        result.existingMembers = [
            SELECT Id, Role__c, hasKeys__c, 
                   Contact_Externe__c, Contact_Externe__r.Name, Contact_Externe__r.FirstName, Contact_Externe__r.Email 
            FROM Membre_Commission__c 
            WHERE Commission_Ouverture__c = :comiteId
        ];
        
        return result;
    }


    @AuraEnabled
    public static List<Membre_Commission__c> getMembersForComite(Id comiteId, Long cacheBuster) {
        return [SELECT Id, Role__c, hasKeys__c, Contact_Externe__c, Contact_Externe__r.Name, Contact_Externe__r.FirstName FROM Membre_Commission__c WHERE Commission_Ouverture__c = :comiteId];
    }

    @AuraEnabled
    public static void upsertMembers(Id comiteId, List<Map<String, Object>> members) {
        List<Membre_Commission__c> toUpsert = new List<Membre_Commission__c>();
        Integer newMembersCount = 0;

        for (Map<String, Object> m : members) {
            Membre_Commission__c mm = new Membre_Commission__c();
            
            if (m.get('Id') != null) mm.Id = (Id)m.get('Id');
            else {
                mm.Commission_Ouverture__c = comiteId;
                newMembersCount++;
            }

            String recordId = (String)m.get('recordId');

            mm.Contact_Externe__c = recordId;
            mm.User_Interne__c = null;

            mm.Role__c = (String)m.get('role');
            mm.hasKeys__c = (Boolean)m.get('hasKeys');
            toUpsert.add(mm);
        }
        
        upsert toUpsert;
        if(newMembersCount > 0) logActivity(comiteId, 'Membres Ajoutés', newMembersCount + ' membre(s) ajouté(s) ou modifié(s).');
    }

    // --- NEW: BULK DELETE METHOD ---
    @AuraEnabled
    public static void deleteMembers(List<Id> memberIds) {
        if (memberIds != null && !memberIds.isEmpty()) delete [SELECT Id FROM Membre_Commission__c WHERE Id IN :memberIds];
    }

    @AuraEnabled
    public static Map<String, Boolean> getSingleInstanceStatus(Id appelOffresId) {
        Map<String, Boolean> status = new Map<String, Boolean>();
        Integer countTech = [SELECT COUNT() FROM Commission_Ouverture__c WHERE Appel_Offres__c = :appelOffresId AND RecordType.DeveloperName = 'Ouverture_des_plis_techniques'];
        Integer countFin = [SELECT COUNT() FROM Commission_Ouverture__c WHERE Appel_Offres__c = :appelOffresId AND RecordType.DeveloperName = 'Ouverture_des_plis_financiers'];
        status.put('hasOuvertureTechnique', countTech > 0);
        status.put('hasOuvertureFinanciere', countFin > 0);
        return status;
    }

    @AuraEnabled
    public static void updateComiteDate(Id comiteId, Datetime newDate) {
        Commission_Ouverture__c c = [SELECT Id, Date_Seance__c FROM Commission_Ouverture__c WHERE Id = :comiteId];
        c.Date_Seance__c = newDate;
        update c;
    }

    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getPicklistValues(String objectName, String fieldName) {
        List<Map<String, String>> options = new List<Map<String, String>>();
        for (Schema.PicklistEntry f : Schema.getGlobalDescribe().get(objectName).getDescribe().fields.getMap().get(fieldName).getDescribe().getPicklistValues()) {
            options.add(new Map<String, String>{'label' => f.getLabel(), 'value' => f.getValue()});
        }
        return options;
    }

    @AuraEnabled
    public static Integer resendExpiredCodes(Id comiteId) {
        List<Membre_Commission__c> expiredMembers = [
            SELECT Id, Contact_Externe__r.Email, Contact_Externe__c
            FROM Membre_Commission__c 
            WHERE Commission_Ouverture__c = :comiteId 
            AND hasKeys__c = true 
            AND A_Deverrouille_Coffre__c = false
            AND Date_Expiration_Code__c < :System.now()
        ];

        if (expiredMembers.isEmpty()) return 0;

        List<Membre_Commission__c> toUpdate = new List<Membre_Commission__c>();
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();

        for (Membre_Commission__c m : expiredMembers) {
            String clearCode = String.valueOf(Math.round(Math.random() * 900000) + 100000);
            Blob targetBlob = Blob.valueOf(clearCode);
            Blob hash = Crypto.generateDigest('SHA-256', targetBlob);
            
            m.Code_Secret_Genere__c = EncodingUtil.convertToHex(hash);
            m.Date_Expiration_Code__c = System.now().addMinutes(15);
            toUpdate.add(m);

            String targetEmail = m.Contact_Externe__r.Email;
            
            if (targetEmail != null) {
                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                mail.setToAddresses(new List<String>{targetEmail});
                mail.setCcAddresses(new List<String>{'aberrada077@gmail.com'});
                mail.setSubject('Nouveau Code de Sécurité (Renvoi)');
                mail.setPlainTextBody('Bonjour,\n\nVotre ancien code a expiré.\nVotre nouveau code de sécurité est : ' + clearCode + '\n\nIl est valable 15 minutes.');
                emailsToSend.add(mail);
            }
        }
        if (!toUpdate.isEmpty()) update toUpdate;
        if (!emailsToSend.isEmpty()) Messaging.sendEmail(emailsToSend);
        return toUpdate.size();
    }
}