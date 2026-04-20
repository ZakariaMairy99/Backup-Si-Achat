/**
* @Description      :   Code d'immobilisation Entity Manager .
* @Author           :   D&A TECHNOLOGIES
* @date             :   
* @Modification Log :
* 1.0       								 D&A TECHNOLOGIES
* -------------------------------------------------------------------------------------
**/
public class EM030_AssetCode {
    
    public static final String SOBJECT_API_NAME = 'AssetCode__c';

    public final static String STATUS_VALID = 'Validé';
    public final static String STATUS_USED = 'Utilisé';
    public final static String STATUS_EN_COURS = 'En cours de création';
    public final static String STATUS_FIELD_API_NAME = 'Status__c';
    
    
    public static List<AssetCode__c> getListByIds(Set<Id> opIds){
        return DM030_AssetCode.getListByIds(opIds);
    }
    
    public static List<AssetCode__c> getListWithPLByIds(Set<Id> assetCodes){
        return DM030_AssetCode.getListWithPLByIds(assetCodes);
    }
    
    public static List<AssetCode__c> getListWithContractLineByIds(Set<Id> assetCodes){
        return DM030_AssetCode.getListWithContractLineByIds(assetCodes);
    }

}