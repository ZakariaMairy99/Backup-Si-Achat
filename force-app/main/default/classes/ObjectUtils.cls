/**
 * @File Name        :  ObjectUtils
 * @Description      :  Utility class for dynamic object queries
 * @Author           :  D&A TECHNOLOGIES
 * @Group            :  Utility
 */
public class ObjectUtils {
    
    /**
     * @description Get records by ID dynamically from any object
     * @param objectName The API name of the SObject (e.g., 'User', 'Account')
     * @param fields The fields to return in comma-separated format (e.g., 'Id,Name,Email')
     * @param ids The Set of IDs to query for
     * @return List of SObjects matching the criteria
     */
    public static List<SObject> getRecordById(String objectName, String fields, Set<Id> ids) {
        if (String.isEmpty(objectName) || String.isEmpty(fields) || ids == null || ids.isEmpty()) {
            return new List<SObject>();
        }
        
        try {
            String query = 'SELECT ' + fields + ' FROM ' + objectName + ' WHERE Id IN :ids';
            return Database.query(query);
        } catch (Exception ex) {
            System.debug('Error in ObjectUtils.getRecordById: ' + ex.getMessage());
            return new List<SObject>();
        }
    }
}