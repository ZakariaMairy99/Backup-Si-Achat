public with sharing class AppelOffreActionService {

    // --- RECORD TYPE IDs ---
    private static final Id RT_AO_RESTREINT = '012fj0000049I1qAAE';
    private static final Id RT_AO_OUVERT = '012fj0000049I1pAAE';

    public static AppelOffreRouterResult createAO(String description, String demandeAchatName, Date deadline) {
        AppelOffreRouterResult res = new AppelOffreRouterResult();

        if (String.isBlank(description)) {
            throw new AppelOffreException('La description est obligatoire pour créer un Appel d\'Offre.');
        }
        
        if (String.isBlank(demandeAchatName)) {
            throw new AppelOffreException('Le nom ou l\'ID de la Demande d\'Achat est obligatoire.');
        }

        Appel_Offres__c newAO = new Appel_Offres__c();
        newAO.Description__c = description;
        newAO.Status__c = 'En cours de création';
        
        newAO.Demande_Achat__c = resolvePurchaseOrderId(demandeAchatName);
        
        if (deadline != null) {
            newAO.Date_Limite_Reponse__c = deadline;
        }

        // --- ATTRIBUTION DU RECORD TYPE RESTREINT ---
        newAO.RecordTypeId = RT_AO_RESTREINT;
        // --------------------------------------------

        insert newAO;

        // Récupérer le Name auto-généré après l'insertion
        Appel_Offres__c savedAO = [SELECT Id, Name FROM Appel_Offres__c WHERE Id = :newAO.Id LIMIT 1];

        res.recordId = savedAO.Id;
        res.success = true;
        res.message = 'L\'Appel d\'Offre ' + savedAO.Name + ' a été créé avec succès.'; 
        return res;
    }

    private static Id resolvePurchaseOrderId(String identifier) {
        String normalizedString = identifier != null ? identifier.trim() : null;
        if (String.isBlank(normalizedString)) {
            return null;
        }

        List<PurchaseOrder__c> matches = new List<PurchaseOrder__c>();

        try {
            Id potentialId = (Id)normalizedString;
            if (potentialId.getSObjectType() == PurchaseOrder__c.SObjectType) {
                matches = [
                    SELECT Id, Name, RecordTypeId 
                    FROM PurchaseOrder__c 
                    WHERE Id = :potentialId 
                    LIMIT 1
                ];
            }
        } catch (Exception e) {}

        if (matches.isEmpty()) {
            matches = [
                SELECT Id, Name, RecordTypeId
                FROM PurchaseOrder__c
                WHERE Name = :normalizedString
                ORDER BY LastModifiedDate DESC
                LIMIT 2
            ];
        }

        if (matches.isEmpty()) {
            String searchPattern = '%' + normalizedString;
            matches = [
                SELECT Id, Name, RecordTypeId
                FROM PurchaseOrder__c
                WHERE Name LIKE :searchPattern
                ORDER BY LastModifiedDate DESC
                LIMIT 2
            ];
        }

        if (matches.isEmpty()) {
            throw new AppelOffreException('Aucune Demande Achat trouvée avec l\'identifiant, le nom ou se terminant par : ' + normalizedString + '.');
        }
        if (matches.size() > 1) {
            throw new AppelOffreException('Plusieurs Demandes Achat se terminent par "' + normalizedString + '". Veuillez être plus précis.');
        }

        PurchaseOrder__c foundDA = matches[0];

        Id targetRecordTypeId = '012fj0000049I2cAAE';
        if (foundDA.RecordTypeId != targetRecordTypeId) {
            throw new AppelOffreException('Action refusée : Vous ne pouvez créer un Appel d\'Offre que pour une Demande d\'Achat normal.');
        }

        return foundDA.Id;
    }

    public static AppelOffreRouterResult updateStatusByName(String objectApiName, String recordName, String newStatus) {
        AppelOffreRouterResult res = new AppelOffreRouterResult();

        if (String.isBlank(recordName) || String.isBlank(newStatus)) {
            throw new AppelOffreException('Nom du record et Nouveau Statut sont obligatoires.');
        }

        String targetObject = String.isBlank(objectApiName) ? 'Appel_Offres__c' : objectApiName.trim();
        if (!Schema.getGlobalDescribe().containsKey(targetObject)) {
            throw new AppelOffreException('Objet invalide: ' + targetObject);
        }

        String statusField = ObjectUtils.getStatusFieldApiName(targetObject);
        if (String.isBlank(statusField)) {
            throw new AppelOffreException('Aucun champ statut détecté pour l\'objet: ' + targetObject);
        }

        String normalizedName = recordName.trim();
        
        List<SObject> records = Database.query(
            'SELECT Id, Name, ' + statusField +
            ' FROM ' + targetObject +
            ' WHERE Name = :normalizedName ORDER BY LastModifiedDate DESC LIMIT 2'
        );

        if (records.isEmpty()) {
            String searchPattern = '%' + normalizedName;
            records = Database.query(
                'SELECT Id, Name, ' + statusField +
                ' FROM ' + targetObject +
                ' WHERE Name LIKE :searchPattern ORDER BY LastModifiedDate DESC LIMIT 2'
            );
        }

        if (records.isEmpty()) {
            throw new AppelOffreException('Aucun record trouvé pour ' + targetObject + ' se terminant par: ' + normalizedName + '.');
        }
        if (records.size() > 1) {
            throw new AppelOffreException('Plusieurs records trouvés pour ' + targetObject + ' se terminant par: ' + normalizedName + '. Veuillez être plus précis.');
        }

        SObject recToUpdate = records[0];
        recToUpdate.put(statusField, newStatus);
        update recToUpdate;

        res.recordId = String.valueOf(recToUpdate.get('Id'));
        res.objectApiName = targetObject;
        res.success = true;
        res.message = 'Succès : Statut mis à jour vers "' + newStatus + '".';
        return res;
    }

    public static AppelOffreRouterResult convertDAtoAO(String demandeAchatName) {
        AppelOffreRouterResult res = new AppelOffreRouterResult();

        if (String.isBlank(demandeAchatName)) {
            throw new AppelOffreException('Le nom ou l\'ID de la Demande Achat est obligatoire.');
        }

        Id daId = resolvePurchaseOrderId(demandeAchatName);

        Appel_Offres__c newAO = new Appel_Offres__c();
        newAO.Demande_Achat__c = daId;
        newAO.Description__c = 'Généré automatiquement par conversion de DA'; 
        newAO.Status__c = 'En cours de création';

        // Facultatif : Attribuer aussi le type restreint lors de la conversion de DA
        newAO.RecordTypeId = RT_AO_RESTREINT; 
        
        insert newAO;

        // Récupérer le Name auto-généré après l'insertion
        Appel_Offres__c savedAO = [SELECT Id, Name FROM Appel_Offres__c WHERE Id = :newAO.Id LIMIT 1];

        res.success = true;
        res.recordId = savedAO.Id;
        res.message = 'L\'Appel d\'Offre ' + savedAO.Name + ' a été créé avec succès par conversion de la DA.';
        
        return res;
    }
    
    public class AppelOffreException extends Exception {}
}