/**
* @Description      :   Code d'immobilisation  DataManager .
* @Author           :   D&A TECHNOLOGIES
* @date             :   
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
public class DM030_AssetCode {
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('AssetCode__c');
    
    public static List<AssetCode__c> getListByIds(Set<Id> assetCodeId) {
       
        List<AssetCode__c> assetList = new List<AssetCode__c>();

        if (assetCodeId != null && assetCodeId.size() > 0) {
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ' FROM AssetCode__c WHERE Id IN :assetCodeId';
            assetList = new List<AssetCode__c>((List<AssetCode__c>)Database.query(soqlQuery));
        }

        
        return assetList;
    }
    
    public static List<AssetCode__c> getListWithPLByIds(Set<Id> assetCodes) {
       
        if (assetCodes != null && assetCodes.size() > 0) {
            return [SELECT Id ,statut__c,(Select Id from PurchaseLignes__r) FROM AssetCode__c WHERE Id IN :assetCodes];    
        }

        return new List<AssetCode__c>();
    }
    
    public static List<AssetCode__c> getListWithContractLineByIds(Set<Id> assetCodes) {
       
        if (assetCodes != null && assetCodes.size() > 0) {
            return [SELECT Id ,statut__c,(Select Id from Lignes_de_contrat__r) FROM AssetCode__c WHERE Id IN :assetCodes];    
        }

        return new List<AssetCode__c>();
    }
 
   
}