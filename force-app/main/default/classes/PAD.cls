/**
 * @File Name        :  PAD
 * @Description      :  Debug and logging utility class
 * @Author           :  D&A TECHNOLOGIES
 * @Group            :  Utility
 */
public class PAD {

    // ─── Variable utilisée par ObjectUtils pour bypass les validations ───
    public static Boolean bypassUpdatePermission = false;

    /**
     * @description Log the beginning of a method
     */
    public static void debugLogBegin(String className, String methodName, String message) {
        System.debug('DEBUG [BEGIN] ' + className + '.' + methodName + ' : ' + message);
    }

    /**
     * @description Log the end of a method
     */
    public static void debugLogEnd(String className, String methodName, String message) {
        System.debug('DEBUG [END] ' + className + '.' + methodName + ' : ' + message);
    }
}