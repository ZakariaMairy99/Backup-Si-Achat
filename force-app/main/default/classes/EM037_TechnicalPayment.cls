/**
 * @author D&A TECHNOLOGIES
 * @date Création
 * @date Modification
 * @description Entite Manager 037 - Gestion de l'objet TechnicalPayment
 */
public with sharing class EM037_TechnicalPayment {

    public final static String PAIEMENT_METHODE_CHECK = 'C';

    public final static String STATUS_VALIDEE = 'Validé(e)';
    public final static String STATUS_EN_COURS_CREATION = 'En cours de création';
    public final static String STATUS_REJECTED = 'Rejeté(e)';

    public final static String RT_RefundsPPR = ObjectUtils.recordTypeIdByDevName( 'TechnicalPayment__c', 'RefundsPPR' );//Les restitutions PPR
    public final static String RT_ProfitParticipations = ObjectUtils.recordTypeIdByDevName( 'TechnicalPayment__c', 'ProfitParticipations' );//Participations aux bénéfices -recouvrement
    public final static String RT_ProfitParticipationsSubscription = ObjectUtils.recordTypeIdByDevName( 'TechnicalPayment__c', 'ProfitParticipationsSubscription' );//Participations aux bénéfices -Subscription
    public final static String RT_IllnessRegulationsWrongly = ObjectUtils.recordTypeIdByDevName( 'TechnicalPayment__c', 'IllnessRegulationsWrongly' );//Les règlements maladie à tort 
    public final static String RT_CoinsuranceRegulations = ObjectUtils.recordTypeIdByDevName( 'TechnicalPayment__c', 'CoinsuranceRegulations' );//Règlement coassurance
    public final static String RT_CFGAndIC = ObjectUtils.recordTypeIdByDevName( 'TechnicalPayment__c', 'CFGAndIC' );//CFG & IC

    /**
     * @author         :  D&A TECHNOLOGIES
     * @date Création  :  03/11/2020
     * @description    :  This method gets TechnicalPayments by filter 
     * @param String   :  soql filter after " WHERE " 
     * @return         :  List des paiements techniques 
     */
    public static List<TechnicalPayment__c> getListByFilters(String filter){
        return DM037_TechnicalPayment.getListByFilters(filter);
    }
}