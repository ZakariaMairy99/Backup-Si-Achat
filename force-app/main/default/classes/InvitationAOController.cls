public with sharing class InvitationAOController {
      @AuraEnabled(cacheable=true)
    public static List<Account> getSuppliers(String searchKey, String category, String recordTypeId) {
        String query = 'SELECT Id, Name, Categorie_fournisseur__c, Industry, EmailPrincipale__c, RecordTypeId ' +
                       'FROM Account WHERE Name != null AND Status__c = \'Validé(e)\' '; 
        
        if (String.isNotBlank(searchKey)) {
            String key = '%' + String.escapeSingleQuotes(searchKey) + '%';
            query += ' AND Name LIKE :key';
        }

        if (String.isNotBlank(category)) {
            query += ' AND Categorie_fournisseur__c INCLUDES (\'' + String.escapeSingleQuotes(category) + '\')';
        }

        if (String.isNotBlank(recordTypeId)) {
            query += ' AND RecordTypeId = :recordTypeId';
        }

        query += ' ORDER BY Name ASC LIMIT 100';
        return Database.query(query);
    }

    @AuraEnabled(cacheable=true)
    public static List<Invitation_AO__c> getInvitedSuppliers(Id aoId) {
        return [
            SELECT Id, Fournisseur__r.Name, Fournisseur__r.Categorie_fournisseur__c, 
                   Fournisseur__r.EmailPrincipale__c, Statut__c, date_d_invite__c
            FROM Invitation_AO__c 
            WHERE Appel_d_offres__c = :aoId
            ORDER BY date_d_invite__c DESC
        ];
    }

    @AuraEnabled
    public static void saveInvitations(Id aoId, List<Id> supplierIds) {
        // Business Rule: Initial status depends on AO status
        Appel_Offres__c ao = [SELECT Status__c FROM Appel_Offres__c WHERE Id = :aoId LIMIT 1];

        if (ao.Status__c != 'En cours de création') {
            throw new AuraHandledException('Ajout des invitations autorisé uniquement lorsque l\'appel d\'offres est en cours de création.');
        }
        
        String initialStatus = 'En cours de création';

        // Check for existing invitations to avoid duplicates
        Set<Id> existingSupplierIds = new Set<Id>();
        for(Invitation_AO__c inv : [SELECT Fournisseur__c FROM Invitation_AO__c WHERE Appel_d_offres__c = :aoId]) {
            existingSupplierIds.add(inv.Fournisseur__c);
        }

        List<Invitation_AO__c> toInsert = new List<Invitation_AO__c>();
        DateTime now = System.now();

        for(Id sId : supplierIds) {
            if(existingSupplierIds.contains(sId)) {
                continue;
            }
            toInsert.add(new Invitation_AO__c(
                Appel_d_offres__c = aoId,
                Fournisseur__c = sId,  
                Statut__c = initialStatus,
                date_d_invite__c = now
            ));
        }

        if(!toInsert.isEmpty()) {
            try {
                insert toInsert;
            } catch(Exception e) {
                throw new AuraHandledException('Erreur lors de l\'enregistrement : ' + e.getMessage());
            }
        }
    }

    @AuraEnabled
    public static void deleteInvitation(Id invitationId) {
        try {
            Invitation_AO__c invitation = [
                SELECT Id, Appel_d_offres__r.Status__c
                FROM Invitation_AO__c
                WHERE Id = :invitationId
                LIMIT 1
            ];

            String aoStatus = invitation.Appel_d_offres__r.Status__c;
            if (aoStatus != 'En cours de création') {
                throw new AuraHandledException('Suppression autorisée uniquement lorsque l\'appel d\'offres est en cours de création.');
            }

            delete invitation;
        } catch (Exception e) {
            throw new AuraHandledException('Erreur suppression: ' + e.getMessage());
        }
    }
}