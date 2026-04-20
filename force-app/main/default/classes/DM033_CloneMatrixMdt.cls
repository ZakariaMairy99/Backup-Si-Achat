/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Data Manager 033 - Gestion des requêtes sur le customMetaData CloneMatrix
 */
public class DM033_CloneMatrixMdt {
    
    public static CloneMatrix__mdt getRecordByObjParent(String clone)
    {
        System.debug('clone '+clone);
         CloneMatrix__mdt cln = [Select ObjectParent__c,ObjectChild__c from CloneMatrix__mdt  Where ObjectParent__c =:  clone LIMIT 1];
         
        return cln;
    }

}