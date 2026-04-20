public class EM007_ReceptionLine {
    public final static String RT_ByQuantity = ObjectUtils.recordTypeIdByDevName('ReceptionLine__c', 'ParQuantity');  
    public final static String RT_ByAmount = ObjectUtils.recordTypeIdByDevName('ReceptionLine__c', 'ParMontant'); 

    /**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @date Modification
    * @description
    */
    public static Map<Id,list<ReceptionLine__c>> getMapByRecpIds(Set<Id> recpIds){
        
        Map<Id,list<ReceptionLine__c>> mapByRecpId = new Map<Id,list<ReceptionLine__c>>();
        List<ReceptionLine__c> listRecpLines = DM007_ReceptionLine.getListByReceptionIds(recpIds);
        for(ReceptionLine__c recLine :listRecpLines){
            if(mapByRecpId.get(recLine.Reception__c) != null){
                mapByRecpId.get(recLine.Reception__c).add(recLine);
            }else{
                mapByRecpId.put(recLine.Reception__c,new list<ReceptionLine__c>{recLine});
            }   
        }
        return mapByRecpId;
    }

}