public without sharing class ContentDocumentLinkTriggerHandler {
    
    public static void handleAfterLink(List<ContentDocumentLink> newLinks) {
        if (newLinks == null || newLinks.isEmpty()) return;

        Set<Id> comiteIds = new Set<Id>();
        
        // 1. Collect IDs
        for (ContentDocumentLink l : newLinks) {
            if (l.LinkedEntityId != null && 
                l.LinkedEntityId.getSObjectType() == Commission_Ouverture__c.SObjectType) {
                comiteIds.add(l.LinkedEntityId);
            }
        }

        if (comiteIds.isEmpty()) return;

        // 2. Query the Commissions to check Status and Record Type
        List<Commission_Ouverture__c> toUpdate = new List<Commission_Ouverture__c>();
        
        List<Commission_Ouverture__c> commissions = [
            SELECT Id, Name, Etat_Seance__c, RecordType.DeveloperName 
            FROM Commission_Ouverture__c 
            WHERE Id IN :comiteIds
        ];

        for (Commission_Ouverture__c c : commissions) {
            System.debug('--- CHECKING COMMISSION: ' + c.Id + ' ---');
            System.debug('   Actual Status: ' + c.Etat_Seance__c);
            System.debug('   Actual RT DevName: ' + c.RecordType.DeveloperName);

            // LOGIC CHECK
            Boolean isDepouillement = (c.RecordType.DeveloperName != null && c.RecordType.DeveloperName.containsIgnoreCase('Depouillement'));
            Boolean isInProgress = (c.Etat_Seance__c == 'En cours');

            if (isDepouillement && isInProgress) {
                System.debug('   >> CONDITIONS MET. Closing session.');
                c.Etat_Seance__c = 'Clôturée';
                toUpdate.add(c);
            } else {
                System.debug('   >> SKIPPING. Is Depouillement? ' + isDepouillement + ' | Is En cours? ' + isInProgress);
            }
        }

        // 3. Update
        if (!toUpdate.isEmpty()) {
            try {
                update toUpdate;
                System.debug('   >> UPDATE SUCCESSFUL');
            } catch (Exception e) {
                System.debug(LoggingLevel.ERROR, '   >> UPDATE FAILED: ' + e.getMessage());
            }
        }
    }
}