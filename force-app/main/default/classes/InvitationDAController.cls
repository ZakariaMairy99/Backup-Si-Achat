public with sharing class InvitationDAController {
    public class DocumentInfo {
        @AuraEnabled public Id contentDocumentId;
        @AuraEnabled public String title;
        @AuraEnabled public String fileType;
        @AuraEnabled public Datetime createdDate;
        @AuraEnabled public String previewUrl;
        @AuraEnabled public String downloadUrl;
    }

    public class InvitationDocumentGroup {
        @AuraEnabled public Id invitationId;
        @AuraEnabled public List<DocumentInfo> documents;

        public InvitationDocumentGroup(Id invitationId) {
            this.invitationId = invitationId;
            this.documents = new List<DocumentInfo>();
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<Account> getSuppliers(String searchKey, String category, String recordTypeId) {
        String query = 'SELECT Id, Name, Categorie_fournisseur__c, Industry, EmailPrincipale__c, RecordTypeId ' +
                       'FROM Account WHERE Name != null AND Status__c = \'Validé(e)\'';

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
    public static List<Invitation_AO__c> getInvitedSuppliers(Id demandeId) {
        return [
            SELECT Id,
                   Fournisseur__c,
                   Fournisseur__r.Name,
                   Fournisseur__r.Categorie_fournisseur__c,
                   Fournisseur__r.EmailPrincipale__c,
                   Statut__c,
                   date_d_invite__c,
                   seen__c
            FROM Invitation_AO__c
            WHERE Demande_d_achat__c = :demandeId
            ORDER BY date_d_invite__c DESC
        ];
    }

    @AuraEnabled(cacheable=true)
    public static String getDemandeStatus(Id demandeId) {
        if (demandeId == null) {
            return null;
        }

        PurchaseOrder__c demande = [
            SELECT Status__c
            FROM PurchaseOrder__c
            WHERE Id = :demandeId
            LIMIT 1
        ];
        return demande.Status__c;
    }

    @AuraEnabled
    public static void saveInvitations(Id demandeId, List<Id> supplierIds) {
        if (demandeId == null) {
            throw new AuraHandledException('La demande d\'achat est obligatoire.');
        }

        assertInvitationActionsAllowed(demandeId);

        if (supplierIds == null || supplierIds.isEmpty()) {
            return;
        }

        Set<Id> existingSupplierIds = new Set<Id>();
        for (Invitation_AO__c inv : [
            SELECT Fournisseur__c
            FROM Invitation_AO__c
            WHERE Demande_d_achat__c = :demandeId
        ]) {
            existingSupplierIds.add(inv.Fournisseur__c);
        }

        List<Invitation_AO__c> toInsert = new List<Invitation_AO__c>();
        Datetime now = System.now();

        for (Id supplierId : supplierIds) {
            if (existingSupplierIds.contains(supplierId)) {
                continue;
            }

            toInsert.add(new Invitation_AO__c(
                Demande_d_achat__c = demandeId,
                Fournisseur__c = supplierId,
                Statut__c = 'En cours de création',
                date_d_invite__c = now,
                seen__c = false
            ));
        }

        if (!toInsert.isEmpty()) {
            try {
                insert toInsert;
            } catch (Exception e) {
                throw new AuraHandledException('Erreur lors de l\'enregistrement : ' + e.getMessage());
            }
        }
    }

    @AuraEnabled
    public static void deleteInvitation(Id invitationId) {
        try {
            Invitation_AO__c invitation = [
                SELECT Id, Demande_d_achat__c
                FROM Invitation_AO__c
                WHERE Id = :invitationId
                LIMIT 1
            ];

            assertInvitationActionsAllowed(invitation.Demande_d_achat__c);
            delete invitation;
        } catch (Exception e) {
            throw new AuraHandledException('Erreur suppression: ' + e.getMessage());
        }
    }

    private static void assertInvitationActionsAllowed(Id demandeId) {
        if (demandeId == null) {
            return;
        }

        PurchaseOrder__c demande = [
            SELECT Status__c
            FROM PurchaseOrder__c
            WHERE Id = :demandeId
            LIMIT 1
        ];

        if (isInvitationLockedStatus(demande.Status__c)) {
            throw new AuraHandledException('Action impossible: la DA est en statut final (' + demande.Status__c + ').');
        }
    }

    private static Boolean isInvitationLockedStatus(String status) {
        if (String.isBlank(status)) {
            return false;
        }

        String normalized = status.toLowerCase();
        return normalized.contains('validation') || normalized.contains('valid') || normalized.contains('rejet') || normalized.contains('annul');
    }

    @AuraEnabled(cacheable=true)
    public static List<InvitationDocumentGroup> getInvitationDocuments(List<Id> invitationIds) {
        if (invitationIds == null || invitationIds.isEmpty()) {
            return new List<InvitationDocumentGroup>();
        }

        Map<Id, InvitationDocumentGroup> grouped = new Map<Id, InvitationDocumentGroup>();
        for (Id invitationId : invitationIds) {
            grouped.put(invitationId, new InvitationDocumentGroup(invitationId));
        }

        Map<Id, Invitation_AO__c> invitationById = new Map<Id, Invitation_AO__c>([
            SELECT Id, Fournisseur__c, Demande_d_achat__c
            FROM Invitation_AO__c
            WHERE Id IN :invitationIds
        ]);

        Map<Id, Set<Id>> demandeToInvitationIds = new Map<Id, Set<Id>>();
        for (Invitation_AO__c inv : invitationById.values()) {
            if (inv.Demande_d_achat__c == null) {
                continue;
            }
            if (!demandeToInvitationIds.containsKey(inv.Demande_d_achat__c)) {
                demandeToInvitationIds.put(inv.Demande_d_achat__c, new Set<Id>());
            }
            demandeToInvitationIds.get(inv.Demande_d_achat__c).add(inv.Id);
        }

        Set<String> dedupeKeys = new Set<String>();

        // 1) Files linked directly to Invitation_AO__c records.
        for (ContentDocumentLink cdl : [
            SELECT LinkedEntityId,
                   ContentDocumentId,
                   ContentDocument.Title,
                   ContentDocument.FileType,
                   ContentDocument.CreatedDate,
                   ContentDocument.LatestPublishedVersionId
            FROM ContentDocumentLink
            WHERE LinkedEntityId IN :invitationIds
            ORDER BY ContentDocument.CreatedDate DESC
        ]) {
            addDocumentToInvitation(grouped, cdl.LinkedEntityId, cdl, dedupeKeys);
        }

        // 2) Files linked to Demande d'achat records (RFQ/DA upload path).
        Set<Id> demandeIds = new Set<Id>(demandeToInvitationIds.keySet());
        if (!demandeIds.isEmpty()) {
            List<ContentDocumentLink> demandeLinks = [
                SELECT LinkedEntityId,
                       ContentDocumentId,
                       ContentDocument.Title,
                       ContentDocument.FileType,
                       ContentDocument.CreatedDate,
                       ContentDocument.LatestPublishedVersionId
                FROM ContentDocumentLink
                WHERE LinkedEntityId IN :demandeIds
                ORDER BY ContentDocument.CreatedDate DESC
            ];

            Map<Id, Id> versionToUploaderAccount = getVersionToUploaderAccountMap(demandeLinks);

            for (ContentDocumentLink cdl : demandeLinks) {
                Set<Id> targetInvitationIds = new Set<Id>();
                Set<Id> invitationIdsForDemande = demandeToInvitationIds.get((Id) cdl.LinkedEntityId);
                Id uploaderAccountId = versionToUploaderAccount.get(cdl.ContentDocument.LatestPublishedVersionId);

                if (invitationIdsForDemande != null) {
                    if (uploaderAccountId != null) {
                        for (Id invitationId : invitationIdsForDemande) {
                            Invitation_AO__c inv = invitationById.get(invitationId);
                            if (inv != null && inv.Fournisseur__c == uploaderAccountId) {
                                targetInvitationIds.add(invitationId);
                            }
                        }
                    }

                    // Fallback: if uploader account is not resolvable, expose file for invitations of this DA.
                    if (targetInvitationIds.isEmpty()) {
                        targetInvitationIds.addAll(invitationIdsForDemande);
                    }
                }

                for (Id invitationId : targetInvitationIds) {
                    addDocumentToInvitation(grouped, invitationId, cdl, dedupeKeys);
                }
            }
        }

        return grouped.values();
    }

    private static void addDocumentToInvitation(
        Map<Id, InvitationDocumentGroup> grouped,
        Id invitationId,
        ContentDocumentLink cdl,
        Set<String> dedupeKeys
    ) {
        if (invitationId == null || cdl == null || !grouped.containsKey(invitationId)) {
            return;
        }

        String dedupeKey = String.valueOf(invitationId) + ':' + String.valueOf(cdl.ContentDocumentId);
        if (dedupeKeys.contains(dedupeKey)) {
            return;
        }

        DocumentInfo info = new DocumentInfo();
        info.contentDocumentId = cdl.ContentDocumentId;
        info.title = cdl.ContentDocument.Title;
        info.fileType = cdl.ContentDocument.FileType;
        info.createdDate = cdl.ContentDocument.CreatedDate;
        if (cdl.ContentDocument.LatestPublishedVersionId != null) {
            info.previewUrl = '/sfc/servlet.shepherd/version/download/' + cdl.ContentDocument.LatestPublishedVersionId + '?operationContext=S1';
        } else {
            info.previewUrl = '/sfc/servlet.shepherd/document/download/' + cdl.ContentDocumentId;
        }
        info.downloadUrl = '/sfc/servlet.shepherd/document/download/' + cdl.ContentDocumentId;

        grouped.get(invitationId).documents.add(info);
        dedupeKeys.add(dedupeKey);
    }

    private static Map<Id, Id> getVersionToUploaderAccountMap(List<ContentDocumentLink> links) {
        Map<Id, Id> versionToUploaderAccount = new Map<Id, Id>();
        if (links == null || links.isEmpty()) {
            return versionToUploaderAccount;
        }

        Set<Id> versionIds = new Set<Id>();
        for (ContentDocumentLink cdl : links) {
            if (cdl.ContentDocument.LatestPublishedVersionId != null) {
                versionIds.add(cdl.ContentDocument.LatestPublishedVersionId);
            }
        }

        if (versionIds.isEmpty()) {
            return versionToUploaderAccount;
        }

        Map<Id, Id> versionToCreatedBy = new Map<Id, Id>();
        Set<Id> userIds = new Set<Id>();
        for (ContentVersion cv : [
            SELECT Id, CreatedById
            FROM ContentVersion
            WHERE Id IN :versionIds
        ]) {
            versionToCreatedBy.put(cv.Id, cv.CreatedById);
            if (cv.CreatedById != null) {
                userIds.add(cv.CreatedById);
            }
        }

        Map<Id, Id> userToAccount = new Map<Id, Id>();
        if (!userIds.isEmpty()) {
            for (User u : [
                SELECT Id, AccountId, Contact.AccountId
                FROM User
                WHERE Id IN :userIds
            ]) {
                Id accountId = u.Contact != null && u.Contact.AccountId != null
                    ? u.Contact.AccountId
                    : u.AccountId;
                if (accountId != null) {
                    userToAccount.put(u.Id, accountId);
                }
            }
        }

        for (Id versionId : versionToCreatedBy.keySet()) {
            Id createdById = versionToCreatedBy.get(versionId);
            if (createdById != null && userToAccount.containsKey(createdById)) {
                versionToUploaderAccount.put(versionId, userToAccount.get(createdById));
            }
        }

        return versionToUploaderAccount;
    }

    @AuraEnabled
    public static void updateInvitationStatusesWhenDemandValidated(Id demandeId) {
        if (demandeId == null) {
            return;
        }

        PurchaseOrder__c demande = [SELECT Status__c FROM PurchaseOrder__c WHERE Id = :demandeId LIMIT 1];

        if (demande.Status__c != 'Validé(e)') {
            return;
        }

        List<Invitation_AO__c> invitationsToUpdate = [
            SELECT Id, Statut__c
            FROM Invitation_AO__c
            WHERE Demande_d_achat__c = :demandeId
            AND Statut__c = 'En cours de création'
        ];

        if (!invitationsToUpdate.isEmpty()) {
            for (Invitation_AO__c inv : invitationsToUpdate) {
                inv.Statut__c = 'Invité';
            }
            try {
                update invitationsToUpdate;
            } catch (Exception e) {
                throw new AuraHandledException('Erreur lors de la mise à jour des statuts : ' + e.getMessage());
            }
        }
    }

    @AuraEnabled
    public static void markInvitationAsSeen(Id invitationId) {
        if (invitationId == null) {
            return;
        }

        Invitation_AO__c invitation = [
            SELECT Id, seen__c
            FROM Invitation_AO__c
            WHERE Id = :invitationId
            LIMIT 1
        ];

        if (!invitation.seen__c) {
            invitation.seen__c = true;
            update invitation;
        }
    }
}