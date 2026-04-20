/**
* @File Name        :  DM010_User
* @Description      :  Gestion des requêtes sur l'objet User.
* @Author           :  D&A TECHNOLOGIES
* @Group            :  Class
* @Modification Log :

* -------------------------------------------------------------------------------------
**/
public with sharing class DM010_User {

    private static String CLASS_NAME = 'DM010_User';

    private static final String ALL_FIELDS = DM000_sObjectDescriber.constructFieldListForQueryFrom('User');
    
    /**
    * @Description      :   This method returns list of users by ids.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :   
    * @Param            :   userIds => list of user Id(s)
    * @Return           :   List<User> list of users
    * @Modification Log :
  
    * -------------------------------------------------------------------------------------
    **/
    public static List<User> getListByIds(Set<Id> userIds) {
        PAD.debugLogBegin(CLASS_NAME, 'getListByIds', '[userIds] :' + userIds);

        List<User> userList = new List<User>();

        if (userIds != null && userIds.size() > 0) {
            String fields = ALL_FIELDS;
            fields += ',Profile.Name';
            String soqlQuery = 'SELECT ' + fields + ' FROM User WHERE Id IN :userIds';
            userList = new List<User>((List<User>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByIds', '[RESULTS] :' + userList);

        return userList;
    }

    /**
    * @Description      :   This method returns list of users in a goup.
    * @Author           :   D&A TECHNOLOGIES
    * @date             :  
    * @Param            :   groupId => group id
    * @Return           :   List<User> list of users
    * @Modification Log :
  
    * -------------------------------------------------------------------------------------
    **/
    public static List<User> getListByGroupId(Id groupId){

        PAD.debugLogBegin(CLASS_NAME, 'getListByGroupId', '[groupId] :' + groupId);

        List<User> userList = new List<User>();

        if (groupId != null) {
            String fields = ALL_FIELDS;
            String soqlQuery = 'SELECT ' + fields + ' FROM User Where Id in (SELECT userorgroupid FROM groupmember WHERE group.id =:groupId)';
            userList = new List<User>((List<User>)Database.query(soqlQuery));
        }

        PAD.debugLogEnd(CLASS_NAME, 'getListByGroupId', '[RESULTS] :' + userList);

        return userList;
    }
    
    
}