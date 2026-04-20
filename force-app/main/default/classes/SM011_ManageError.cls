/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @description Class Used as a Service for Error Management
 */
public with sharing class SM011_ManageError {

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     * @param  Id recordId: ID d'enregistrement qui déclenche l'erreur
     * @param String action : le nom d'action 
     * @param String msgError : Message d'erreur 
     */
    public static void createErrorRecord( List<WR002_GetSfdcError> listSfdcErr){
        List<SFDCError__c> errorsToInsert = new List<SFDCError__c>();

        for( WR002_GetSfdcError sfdcErr : listSfdcErr){
            SFDCError__c err = new SFDCError__c();
            err.Status__c = EM035_SFDCError.STATUS_OPEN ;
            err.RecordId__c = sfdcErr.recordId ;
            err.ClassName__c = sfdcErr.className ;
            err.Action__c = sfdcErr.action ;
            err.ActionDate__c = datetime.now();
            err.ErrorMessage__c = sfdcErr.msgError ;
            errorsToInsert.add(err);
        }

        if(errorsToInsert.size() > 0){
            insert errorsToInsert; 
        }
    }

}