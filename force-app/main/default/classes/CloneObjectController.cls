/**
* @File Name        :  CloneObjectController
* @Description      :  Data Manager 024 : Gestion du clonage des objets.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
public with sharing class CloneObjectController {
    @AuraEnabled
    public static Id getFieldsBySet(Id recordId) {
        return  SM022_ObjectClone.getFieldsBySet(recordId);

    }
}