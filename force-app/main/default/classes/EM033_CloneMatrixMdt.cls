/**
* @author D&A TECHNOLOGIES
* @date Création 
* @date Modification
* @description Entity Manager 033 - Gestion des requêtes sur le customMetaData CloneMatrix
*/
public class EM033_CloneMatrixMdt {
    public static CloneMatrix__mdt getRecordByObjParent(String clone)
    {
        CloneMatrix__mdt cln = DM033_CloneMatrixMdt.getRecordByObjParent(clone);
        return cln;
    }
    
    
}