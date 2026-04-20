public class EM004_PurchasingLine {

    //debut : aniss
    public final static String RT_WITH_CATALOG = ObjectUtils.recordTypeIdByDevName( 'PurchasingLine__c', 'PurchasingLineWithCatalog' );
    public final static String RT_WITHOUT_CATALOG = ObjectUtils.recordTypeIdByDevName( 'PurchasingLine__c', 'PurchasingLineWithoutCatalog' );
    public final static String RT_MISE_DISPOSITION = ObjectUtils.recordTypeIdByDevName( 'PurchasingLine__c', 'LigneDemandeMiseADisposition' );

    public final static String TYPE_PRODUCT_ASSET = 'Asset';
    public final static String ACCOUNT_ASSIGNEMENT_ASSET = 'A (Asset)';
    public final static String ACCOUNT_ASSIGNEMENT_COST = 'K (CostCenter)';
    //fin

    private static String CLASS_NAME = 'EM004_PurchasingLine';
    public  final static String SOBJECT_API_NAME  = 'PurchasingLine__c';

    /**
    * @Description      :   This method returns list of purchasing lines by PL ids.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :  
    * @Param            :   invoiceIds => list of purchasing lines Id(s)
    * @Return           :   List<PurchasingLine__c> list of Purchasing lines
    * @Modification Log :

    * -------------------------------------------------------------------------------------
    **/
    public static List<PurchasingLine__c> getListByIds(Set<Id> purchasingLineIds) {
        PAD.debugLogBegin(CLASS_NAME, 'getListByIds', '[purchasingLineIds] :' + purchasingLineIds);

        List<PurchasingLine__c> plList = DM004_PurchasingLine.getListByIds(purchasingLineIds);

        PAD.debugLogEnd(CLASS_NAME, 'getListByIds', '[RESULTS] :' + plList);
        return plList;
    }

    /**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @description 
    */
    public static List<PurchasingLine__c> getListPoId(Set<Id> poIds){                                            
        return DM004_PurchasingLine.getListByPoIds(poIds);
    }


    /**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @description 
    */
    public static Map<Id,List<PurchasingLine__c>> getMapLinesByPoIds(Set<Id> poIds){  
        Map<Id,List<PurchasingLine__c>> mapListPoLinesByPoId = new Map<Id,List<PurchasingLine__c>>();                                          
        List<PurchasingLine__c> poLines = DM004_PurchasingLine.getListByPoIds(poIds);
        for(PurchasingLine__c pol : poLines){
            if(mapListPoLinesByPoId.get(pol.PurchaseOrder__c) != null){
                mapListPoLinesByPoId.get(pol.PurchaseOrder__c).add(pol);
            }else{
                mapListPoLinesByPoId.put(pol.PurchaseOrder__c,new list<PurchasingLine__c>{pol});
            }
        }
        return mapListPoLinesByPoId;
    }
    
    /**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @description 
    */    
    public static Map<String,list<PurchasingLine__c>> getMapByPoAndProviderIds(Set<Id> poIds){
        
        Map<String,list<PurchasingLine__c>> mapByPoId = new Map<String,list<PurchasingLine__c>>();
        List<PurchasingLine__c> listPa = DM004_PurchasingLine.getListByPoIds(poIds);
        for(PurchasingLine__c pol :listPa){
            if(pol.Supplier__c != null){
                String key = String.valueOf(pol.PurchaseOrder__c) + String.valueOf(pol.Supplier__c);
                
                if(mapByPoId.get(key) != null){
                    mapByPoId.get(key).add(pol);
                }else{
                    mapByPoId.put(key,new list<PurchasingLine__c>{pol});
                }
            }else if(pol.PurchaseOrder__r.Supplier__c != null){
                String key = String.valueOf(pol.PurchaseOrder__c) + String.valueOf(pol.PurchaseOrder__r.Supplier__c);
                if(mapByPoId.get(key) != null){
                    mapByPoId.get(key).add(pol);
                }else{
                    mapByPoId.put(key,new list<PurchasingLine__c>{pol});
                }                
            }
        }
        return mapByPoId;
    }

    public static List<PurchasingLine__c> getListByBCIds(Set<Id> BcIds) {
        return DM004_PurchasingLine.getListByBCIds(BcIds);
    }

    
    public static Map<Id,list<PurchasingLine__c>> getMapByBCIds(Set<Id> bcIds){ 
        List<PurchasingLine__c> listPa = DM004_PurchasingLine.getListByBCIds(BcIds);
        Map<Id,list<PurchasingLine__c>> mapByBcId = new Map<Id,list<PurchasingLine__c>>();
        system.debug('test test test okey + + + + ' + listPa);
        for(PurchasingLine__c pol :listPa){
            //system.debug('test test test okey + + + + ' + mapByBcId.get(pol.OrderForm__c));
            if(mapByBcId.get(pol.OrderForm__c) != null){
                mapByBcId.get(pol.OrderForm__c).add(pol);
            }else{
                mapByBcId.put(pol.OrderForm__c,new list<PurchasingLine__c>{pol});
            }
        }
        return mapByBcId;
    }


    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification 
     * @description Méthode permettant d'ajouter des lignes d'achat 
     * @param purchasingLines list des lignes d'achat
     */
    @AuraEnabled
	public static void insertPurchasingLines(List<PurchasingLine__c> purchasingLines) {
        DM004_PurchasingLine.insertPurchasingLines(purchasingLines);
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
    public static List<PurchasingLine__c> getListByAssetCodeIds(Set<Id> assetCodeIds){
        PAD.debugLogBegin(CLASS_NAME, 'getListByAssetCodeIds', '[assetCodeIds] :' + assetCodeIds);
        
        List<PurchasingLine__c> plList = DM004_PurchasingLine.getListByAssetCodeIds(assetCodeIds);
        
        PAD.debugLogEnd(CLASS_NAME, 'getListByAssetCodeIds', '[RESULTS] :' + plList);
        return plList;
    }
}