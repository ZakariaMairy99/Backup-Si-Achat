public class DM004_PurchasingLine {
    // Class' name 
    private static String CLASS_NAME = 'DM004_PurchasingLine';
    
    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('PurchasingLine__c');
    
    /**
    * @Description      :   This method returns list of purchasing lines by PL ids.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :  
    * @Param            :   invoiceIds => list of purchasing line Id(s)
    * @Return           :   List<PurchasingLine__c> list of Purchasing lines
    * @Modification Log :
   
    * -------------------------------------------------------------------------------------
    **/
    public static List<PurchasingLine__c> getListByIds(Set<Id> purchasingLineIds) {
        PAD.debugLogBegin(CLASS_NAME, 'getListByIds', '[purchasingLineIds] :' + purchasingLineIds);

        List<PurchasingLine__c> plList = new List<PurchasingLine__c>();

        if (purchasingLineIds != null && purchasingLineIds.size() > 0) {
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ' FROM PurchasingLine__c WHERE Id IN :purchasingLineIds';
            plList = new List<PurchasingLine__c>((List<PurchasingLine__c>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByIds', '[RESULTS] :' + plList);
        return plList;
    }
    
    
    
     /**
    * @Description      :   This method returns list of purchasing lines AND Asset status by PL ids .
    * @Author           :   D&A TECHNOLOGIES
    * @date             :    
    * @Modification Log :
  
    * -------------------------------------------------------------------------------------
    **/
    public static List<PurchasingLine__c> getListByPurchaseOrder(Set<Id> purchasingOrderIds) {
        PAD.debugLogBegin(CLASS_NAME, 'getListByPurchaseOrder', '[purchasingOrderIds] :' + purchasingOrderIds);

        List<PurchasingLine__c> plList = new List<PurchasingLine__c>();

        if (purchasingOrderIds != null && purchasingOrderIds.size() > 0) {
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ',AssetCode__r.statut__c FROM PurchasingLine__c WHERE PurchaseOrder__c IN :purchasingOrderIds';
            plList = new List<PurchasingLine__c>((List<PurchasingLine__c>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByPurchaseOrder', '[RESULTS] :' + plList);
        return plList;
    }
    
    
    public static List<PurchasingLine__c> getListByPoIds(Set<Id> poIds) {
        
        PAD.debugLogBegin(CLASS_NAME, 'getListByPoIds', '[poIds] :' + poIds);
        
        List<PurchasingLine__c> polList = new List<PurchasingLine__c>();

        if (poIds != null && poIds.size() > 0) {
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ',PurchaseOrder__r.OwnerId,PurchaseOrder__r.Supplier__c,CostCenter__r.CostCenterCode__c,PurchaseOrder__r.TotalCostTTC__c,'+
                                'PurchaseOrder__r.RecordType.DeveloperName,PurchaseOrder__r.country__c,PurchaseFamilyCode__r.PurchaseFamilyCode__c FROM PurchasingLine__c WHERE PurchaseOrder__c IN :poIds';
            polList = new List<PurchasingLine__c>((List<PurchasingLine__c>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByPoIds', '[RESULTS] :' + polList);

        return polList;
    }
    
    public static List<PurchasingLine__c> getListByBCIds(Set<Id> BcIds) {
        
        PAD.debugLogBegin(CLASS_NAME, 'getListByBCIds', '[BcIds] :' + BcIds);
        
        List<PurchasingLine__c> polList = new List<PurchasingLine__c>();
        
        if (BcIds != null && BcIds.size() > 0) {
            String fields = ALL_FIELDS;
            fields += ',TVACode__r.VAT__c,DeliveryPlace__r.Name';
            String soqlQuery = 'SELECT ' + fields + ' FROM PurchasingLine__c WHERE 	OrderForm__c IN :BcIds';
            polList = new List<PurchasingLine__c>((List<PurchasingLine__c>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByPoIds', '[RESULTS] :' + polList);

        return polList;
    }
    

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 27/07/2020
     * @date Modification
     * @description
     */
    public static void insertPurchasingLines(List<PurchasingLine__c> purchasingLines) {

        PAD.debugLogBegin(CLASS_NAME, 'insertPurchasingLines', '[purchasingLines] :' + purchasingLines);

        if (purchasingLines != null && purchasingLines.size() > 0) {
            insert purchasingLines;
        }

        PAD.debugLogEnd(CLASS_NAME, 'insertPurchasingLines', '[RESULTS] :' + purchasingLines);
    }
    
    /**
    * @Description      :   This method returns list of purchasing lines by asset code ids.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   assetCodeIds => set of asset code Id(s)
    * @Return           :   List<PurchasingLine__c> list of Purchasing lines
    * @Modification Log :
   
    * -------------------------------------------------------------------------------------
    **/
    public static List<PurchasingLine__c> getListByAssetCodeIds(Set<Id> assetCodeIds) {
        PAD.debugLogBegin(CLASS_NAME, 'getListByAssetCodeIds', '[assetCodeIds] :' + assetCodeIds);

        List<PurchasingLine__c> plList = new List<PurchasingLine__c>();

        if (assetCodeIds != null && assetCodeIds.size() > 0) {
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ' FROM PurchasingLine__c WHERE AssetCode__c IN :assetCodeIds';
            plList = new List<PurchasingLine__c>((List<PurchasingLine__c>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByAssetCodeIds', '[RESULTS] :' + plList);
        return plList;
    }
}