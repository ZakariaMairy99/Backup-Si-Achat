public with sharing class SupplierInvitationPortalController {
    public class InvitationDetail {
        @AuraEnabled public Id invitationId;
        @AuraEnabled public String demandeNumber;
        @AuraEnabled public String demandeTitle;
        @AuraEnabled public String demandeDescription;
        @AuraEnabled public String status;
        @AuraEnabled public DateTime inviteDate;
        @AuraEnabled public List<DocumentInfo> uploadedDocuments;

        public InvitationDetail() {
            this.uploadedDocuments = new List<DocumentInfo>();
        }
    }

    public class DocumentInfo {
        @AuraEnabled public Id contentDocumentId;
        @AuraEnabled public String title;
        @AuraEnabled public String fileType;
        @AuraEnabled public Datetime createdDate;
        @AuraEnabled public String downloadUrl;
    }

    @AuraEnabled(cacheable=true)
    public static Account getSupplierInfo() {
        try {
            User currentUser = [SELECT AccountId FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
            if (currentUser.AccountId == null) {
                throw new AuraHandledException('Aucun compte fournisseur associe a cet utilisateur.');
            }

            return [
                SELECT Id, Name, EmailPrincipale__c, Phone
                FROM Account
                WHERE Id = :currentUser.AccountId
                LIMIT 1
            ];
        } catch (Exception e) {
            throw new AuraHandledException('Erreur lors du chargement du profil: ' + e.getMessage());
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<InvitationDetail> getMyInvitations() {
        try {
            User currentUser = [SELECT AccountId FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
            if (currentUser.AccountId == null) {
                return new List<InvitationDetail>();
            }

            List<InvitationDetail> results = new List<InvitationDetail>();
            List<Invitation_AO__c> invitations = [
                SELECT Id,
                       Demande_d_achat__c,
                       Demande_d_achat__r.Name,
                       Demande_d_achat__r.Description__c,
                       Statut__c,
                       date_d_invite__c
                FROM Invitation_AO__c
                WHERE Fournisseur__c = :currentUser.AccountId
                ORDER BY date_d_invite__c DESC
            ];

            Map<Id, List<DocumentInfo>> docsByInvitation = new Map<Id, List<DocumentInfo>>();
            Set<Id> invitationIds = new Set<Id>();
            for (Invitation_AO__c invitation : invitations) {
                invitationIds.add(invitation.Id);
                docsByInvitation.put(invitation.Id, new List<DocumentInfo>());
            }

            if (!invitationIds.isEmpty()) {
                for (ContentVersion version : [
                    SELECT Id, ContentDocumentId, FirstPublishLocationId, Title, FileType, CreatedDate
                    FROM ContentVersion
                    WHERE IsLatest = true AND FirstPublishLocationId IN :invitationIds
                    ORDER BY CreatedDate DESC
                ]) {
                    DocumentInfo info = new DocumentInfo();
                    info.contentDocumentId = version.ContentDocumentId;
                    info.title = version.Title;
                    info.fileType = version.FileType;
                    info.createdDate = version.CreatedDate;
                    info.downloadUrl = '/sfc/servlet.shepherd/document/download/' + version.ContentDocumentId;
                    if (docsByInvitation.containsKey(version.FirstPublishLocationId)) {
                        docsByInvitation.get(version.FirstPublishLocationId).add(info);
                    }
                }
            }

            for (Invitation_AO__c inv : invitations) {
                InvitationDetail detail = new InvitationDetail();
                detail.invitationId = inv.Id;
                detail.demandeNumber = inv.Demande_d_achat__r.Name;
                detail.demandeTitle = inv.Demande_d_achat__r.Name;
                detail.demandeDescription = inv.Demande_d_achat__r.Description__c;
                detail.status = inv.Statut__c;
                detail.inviteDate = inv.date_d_invite__c;
                detail.uploadedDocuments = docsByInvitation.containsKey(inv.Id) ? docsByInvitation.get(inv.Id) : new List<DocumentInfo>();
                results.add(detail);
            }

            return results;
        } catch (Exception e) {
            throw new AuraHandledException('Erreur lors du chargement des invitations: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void updateInvitationStatus(Id invitationId, String newStatus) {
        try {
            if (newStatus != 'Acceptée' && newStatus != 'Refusée') {
                throw new AuraHandledException('Statut invalide.');
            }

            Invitation_AO__c invitation = [
                SELECT Id, Statut__c
                FROM Invitation_AO__c
                WHERE Id = :invitationId
                LIMIT 1
            ];

            invitation.Statut__c = newStatus;
            update invitation;
        } catch (Exception e) {
            throw new AuraHandledException('Erreur lors de la mise a jour: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static String uploadDocument(Id invitationId, String fileName, String base64Content) {
        try {
            if (invitationId == null || String.isBlank(fileName) || String.isBlank(base64Content)) {
                throw new AuraHandledException('Parametres invalides.');
            }

            ContentVersion cv = new ContentVersion();
            cv.Title = fileName;
            cv.VersionData = EncodingUtil.base64Decode(base64Content);
            cv.PathOnClient = fileName;
            cv.FirstPublishLocationId = invitationId;
            insert cv;

            ContentVersion insertedCV = [
                SELECT Id, ContentDocumentId
                FROM ContentVersion
                WHERE Id = :cv.Id
                LIMIT 1
            ];

            return insertedCV.ContentDocumentId;
        } catch (Exception e) {
            throw new AuraHandledException('Erreur lors du chargement du fichier: ' + e.getMessage());
        }
    }
}