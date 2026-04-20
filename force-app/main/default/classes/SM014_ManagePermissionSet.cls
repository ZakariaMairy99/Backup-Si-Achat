/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @description UserTrigger
 */
public with sharing class SM014_ManagePermissionSet {

    public static final String CIMA_PERMISSIONSET_ID = EM020_PermissionSet.getIdByName(EM020_PermissionSet.SI_ACHAT_CIMA);
    public static final String MAROC_PERMISSIONSET_ID = EM020_PermissionSet.getIdByName(EM020_PermissionSet.SI_ACHAT_MAROC);
    public static final String API_PAYS_MAROC = EM010_User.PAYS_MAROC ;
    public static final String SALESFORCE_LICENSE = 'Salesforce';

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @description  methode utilsée dans le trigger afterUpdate de l'objet "User" 
     * ************ une fois on change 'Country__c' vers 'Maroc' on assigne auto la permissionSet 'SI_Achat_Maroc' à l'utilisateur et on supprime la permissionSet 'SI_Achat_Cima' si elle est deja assignée
     
     */
    public static void updateUserPermissionSetAssignment(List<User> listUser,map<Id,User> oldMap) {

        List<PermissionSetAssignment> lstPerSetAssToInsert = new List<PermissionSetAssignment>();
        Map<Id,User> mapUserByUserId = new Map<Id,User>(); 
        Set<Id> userMarocIds = new Set<Id>();
        Set<Id> userCimaIds = new Set<Id>();
        Map<Id,User> mapUserLicenseNameById = new Map<Id,User>((List<User>)ObjectUtils.getRecordById('User','Id,Profile.UserLicense.Name',oldMap.keyset()));

        for ( User usr : listUser ){
            String userLicenseName = mapUserLicenseNameById.get(usr.Id).Profile.UserLicense.Name ;
            if(usr.IsActive == true &&  userLicenseName == SALESFORCE_LICENSE ){
                User oldUser = oldMap.get(usr.Id) ;
                if ( usr.Country__c != oldUser.Country__c ){      
                    mapUserByUserId.put(usr.Id , usr);
                    if(oldUser.Country__c == API_PAYS_MAROC){
                        userMarocIds.add(oldUser.Id);
                    }else{
                        userCimaIds.add(oldUser.Id);
                    }
                }
            }
        }
        
        if( mapUserByUserId.size() > 0 ) {

            Map<Id,PermissionSetAssignment> mapMarocPerSetAssByUsrId = 
                    EM021_PermissionSetAssignment.getMapPerSetAssByUsrId(MAROC_PERMISSIONSET_ID,mapUserByUserId.keySet());

            Map<Id,PermissionSetAssignment> mapCimaPerSetAssByUsrId =
                    EM021_PermissionSetAssignment.getMapPerSetAssByUsrId(CIMA_PERMISSIONSET_ID,mapUserByUserId.keySet());

            if(userMarocIds.size() > 0){
                List<PermissionSetAssignment> lstMarocPerSetAss = new List<PermissionSetAssignment>();
                for( Id userId : userMarocIds ) {
                    if( mapMarocPerSetAssByUsrId.get(userId) != null ){
                        lstMarocPerSetAss.add(mapMarocPerSetAssByUsrId.get(userId));
                    }
                }
                if( lstMarocPerSetAss.size() > 0 ){ delete lstMarocPerSetAss; }
            }

            if(userCimaIds.size() > 0){
                List<PermissionSetAssignment> lstCimaPerSetAss = new List<PermissionSetAssignment>();
                for( Id userId : userCimaIds ) {
                    if( mapCimaPerSetAssByUsrId.get(userId) != null ){
                        lstCimaPerSetAss.add(mapCimaPerSetAssByUsrId.get(userId));
                    }
                }
                if( lstCimaPerSetAss.size() > 0 ){ delete lstCimaPerSetAss; }
            }

            for(Id userId : mapUserByUserId.keySet() ){
                User userInfos = mapUserByUserId.get(userId) ;
                PermissionSetAssignment newPerSetAss = new PermissionSetAssignment();
                
                if(userInfos.Country__c == API_PAYS_MAROC){
                    if( mapMarocPerSetAssByUsrId.get(userId) != null ){ continue; }
                    newPerSetAss.PermissionSetId = MAROC_PERMISSIONSET_ID;
                }else{
                    if( mapCimaPerSetAssByUsrId.get(userId) != null ){ continue; }
                    newPerSetAss.PermissionSetId = CIMA_PERMISSIONSET_ID;
                }
                newPerSetAss.AssigneeId = userId ;

                lstPerSetAssToInsert.add(newPerSetAss);
            }

            if( lstPerSetAssToInsert.size() > 0 ){
                insert lstPerSetAssToInsert ;
            }
        }
    }


    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @description  methode utilsée dans le trigger afterInsert de l'objet "User" 
     * ************ Si 'Country__c' == 'Maroc' on assigne auto la permissionSet 'SI_Achat_Maroc' à l'utilisateur
      
     */
    public static void addUserPermissionSetAssignment(List<User> listUser , map<Id,User> newMap ) {

        List<PermissionSetAssignment> lstPerSetAssToInsert = new List<PermissionSetAssignment>();
        Map<Id,User> mapUserLicenseNameById = new Map<Id,User>((List<User>)ObjectUtils.getRecordById('User','Id,Profile.UserLicense.Name',newMap.keyset()));

        for ( User usr : listUser ){
            String userLicenseName = mapUserLicenseNameById.get(usr.Id).Profile.UserLicense.Name ;

            if(usr.IsActive == true && userLicenseName == SALESFORCE_LICENSE ){
                PermissionSetAssignment newPerSetAss = new PermissionSetAssignment();
                newPerSetAss.AssigneeId = usr.Id ;
                if(usr.Country__c == API_PAYS_MAROC){
                    newPerSetAss.PermissionSetId = MAROC_PERMISSIONSET_ID;
                }else {
                    newPerSetAss.PermissionSetId = CIMA_PERMISSIONSET_ID;    
                }
                
                lstPerSetAssToInsert.add(newPerSetAss);
            }
        }

        if( lstPerSetAssToInsert.size() > 0 ){
            insert lstPerSetAssToInsert ;
        }
    }
}