public class EM002_PurchaseOrder {

  public final static String STATUS_VALIDEE = 'Validé(e)';
  public final static String STATUS_TRANSFORME_BON_COMMANDE = 'Transformer en bon de commande';
  public final static String STATUS_PARTIALLY_RECEIVED = 'Partiellement reçue';
  public final static String STATUS_RECEIVED = 'Reçue';
  public final static String STATUS_REJECTED = 'Rejeté(e)';
  public final static String STATUS_DA_REJECTED = 'DA Rejetée';
  public final static String STATUS_BEING_CREATED = 'En cours de création';
  public final static String STATUS_DA_BEING_CREATED = 'DA en cours de création';
  public final static String STATUS_DA_BEING_VALIDATED = 'DA en cours de validation';
  public final static String STATUS_DA_BEING_REJECTED = 'DA Rejetée';
  
  
  
  public final static String SOBJECT_API_NAME = 'PurchaseOrder__c';
  
  public final static String MISE_A_DISPOSITION_RECORD_TYPE_DEV_NAME = 'DemandeMiseDisposition';
  public final static String AVEC_CATALOGUE_RECORD_TYPE_DEV_NAME = 'Demande_D_achat_Avec_Catalogue';
  public final static String HORS_CATALOGUE_RECORD_TYPE_DEV_NAME = 'Demande_D_achat_Hors_Catalogue';
  public final static String ENTETE_DEMANDE_ACHAT_RECORD_TYPE_DEV_NAME = 'Entete_D_Une_Demande_D_Achat';
  public final static String CONSULTATION_RESTREINTE_RECORD_TYPE_DEV_NAME = 'Demande_D_achat_avec_consultation_restreinte';
  public final static String FOURNITURE_RECORD_TYPE_DEV_NAME = 'Demande_de_Fourniture';

  public final static String RT_HORS_CATALOGUE = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c' , 'Demande_D_achat_Hors_Catalogue');
  public final static String RT_WITH_CATALOGUE = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c' , 'Demande_D_achat_Avec_Catalogue');
  public final static String RT_MISE_A_DISPOSITION= ObjectUtils.recordTypeIdByDevName( 'PurchaseOrder__c' ,'DemandeMiseDisposition');
  public final static String RT_ENTETE_DEMANDE_ACHAT= ObjectUtils.recordTypeIdByDevName( 'PurchaseOrder__c' ,'Entete_D_Une_Demande_D_Achat');
  public final static String RT_CONSULTATION_RESTREINTE= ObjectUtils.recordTypeIdByDevName( 'PurchaseOrder__c' ,'Demande_D_achat_avec_consultation_restreinte');
  public final static String RT_FOURNITURE = ObjectUtils.recordTypeIdByDevName('PurchaseOrder__c', 'Demande_de_Fourniture');
  
  
  public final static String STATUS_FIELD_API_NAME = 'Status__c';
  
  
  public static List<PurchaseOrder__c> getListByIds(Set<Id> opIds){
      return DM002_PurchaseOrder.getListByIds(opIds);
  }
  
      
  /**
  * @author D&A TECHNOLOGIES
  * @date Création 
  * @date Modification 
  * @description get total amount of ttc 
  */
  public static Decimal getTotalAmountTTC(Id recordId){
      return DM002_PurchaseOrder.getTotalAmountTTC(recordId);
  }
  /**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @description - permet d'avoir le RecordType en passant Id de l'enregistrement
    * @param  SobjectName - le nom de l'objet / recordId - Id de l'enregistrement
    * @return Id du RecordType
    */
    public static PurchaseOrder__c getRecordByTypeRecordId( Id recordId){

    return DM002_PurchaseOrder.getRecordTypeByRecordId(recordId);

  }

      
  /**
    * @author D&A TECHNOLOGIES
    * @date Création 
    * @description - get purchaseOrder with ProcessInstance Id
    * @param  SobjectName -  Map<Id, PurchaseOrder__c>  , PurchaseOrderMap with purchaseOrder Id
    */
    public static List<PurchaseOrder__c> getListWithProcessInstanceId(  Map<Id, PurchaseOrder__c> rejectedStatements ){

      return DM002_PurchaseOrder.getListWithProcessInstanceId( rejectedStatements );

  }
     
}