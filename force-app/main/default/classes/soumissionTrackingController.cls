public without sharing class soumissionTrackingController {
    
    @AuraEnabled(cacheable=true)
    public static TrackingWrapper getSubmissionStatus(Id submissionId) {
        try {
            Id targetId = submissionId;

            // Si mis dans Experience Cloud sans ID, on cherche la soumission liée à l'utilisateur
            if (targetId == null) {
                List<Soumission__c> userSoumissions = [SELECT Id FROM Soumission__c 
                                                      WHERE OwnerId = :UserInfo.getUserId() 
                                                      OR CreatedById = :UserInfo.getUserId()
                                                      ORDER BY CreatedDate DESC LIMIT 1];
                if (!userSoumissions.isEmpty()) {
                    targetId = userSoumissions[0].Id;
                }
            }

            if (targetId == null) {
                return null;
            }
            
            List<Soumission__c> soumissions = [SELECT Id, Name, Statut__c, Appel_Offres__c, 
                                        Appel_Offres__r.Name, Appel_Offres__r.Phase_Actuelle_Comite__c 
                                        FROM Soumission__c WHERE Id = :targetId LIMIT 1];
            
            if (soumissions.isEmpty()) {
                return null;
            }
            Soumission__c soumission = soumissions[0];
            
            List<Commission_Ouverture__c> comites = new List<Commission_Ouverture__c>();
            if (soumission.Appel_Offres__c != null) {
                comites = [SELECT Id, RecordType.DeveloperName, Etat_Seance__c 
                          FROM Commission_Ouverture__c 
                          WHERE Appel_Offres__c = :soumission.Appel_Offres__c];
            }
            
            TrackingWrapper wrapper = new TrackingWrapper();
            wrapper.submissionName = soumission.Name;
            wrapper.aoName = soumission.Appel_Offres__r != null ? soumission.Appel_Offres__r.Name : 'N/A';
            wrapper.currentPhaseAO = soumission.Appel_Offres__r != null ? soumission.Appel_Offres__r.Phase_Actuelle_Comite__c : '-';
            wrapper.lastUpdated = System.now().format('dd/MM/yyyy HH:mm');
            
            wrapper.steps = new List<StepWrapper>();
            
            wrapper.steps.add(createStep('Ouverture des plis techniques', 'Ouverture_des_plis_techniques', comites));
            wrapper.steps.add(createStep('Comité technique', 'Depouillement_technique', comites));
            wrapper.steps.add(createStep('Ouverture des plis financiers', 'Ouverture_des_plis_financiers', comites));
            wrapper.steps.add(createStep('Comité financier', 'Depouillement_financier', comites));
            wrapper.steps.add(createStep('Adjudication', 'Adjudication', comites));
            
            return wrapper;
        } catch (Exception e) {
            throw new AuraHandledException('Erreur récupération suivi : ' + e.getMessage());
        }
    }

    
    private static StepWrapper createStep(String label, String devName, List<Commission_Ouverture__c> comites) {
        StepWrapper sw = new StepWrapper();
        sw.label = label;
        sw.status = 'not-started'; 
        
        for(Commission_Ouverture__c c : comites) {
            if(c.RecordType != null && c.RecordType.DeveloperName == devName) {
                // Si la séance est Clôturée, l'étape est terminée
                if(c.Etat_Seance__c == 'Clôturée' || c.Etat_Seance__c == 'Terminée') { 
                    sw.status = 'termine';
                } else {
                    sw.status = 'en-cours';
                }
                break; 
            }
        }
        return sw;
    }

    public class TrackingWrapper {
        @AuraEnabled public String submissionName;
        @AuraEnabled public String aoName;
        @AuraEnabled public String currentPhaseAO;
        @AuraEnabled public String lastUpdated;
        @AuraEnabled public List<StepWrapper> steps;
    }

    public class StepWrapper {
        @AuraEnabled public String label;
        @AuraEnabled public String status; 
    }
}