public with sharing class OrgThemeController {
    
    /**
     * Get branding colors from App_Branding__c custom object
     * Falls back to org theme if no custom branding is configured
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, String> getAppBrandingColors(String appIdentifier) {
        Map<String, String> colors = new Map<String, String>();
        
        try {
            // First try to get from App_Branding__c custom object by active configuration
            List<App_Branding__c> brandings = [
                SELECT Name, App_Identifier__c, Primary_Color__c, Is_Enabled__c
                FROM App_Branding__c
                WHERE Is_Enabled__c = true
                AND (App_Identifier__c = :appIdentifier OR App_Identifier__c = NULL)
                ORDER BY App_Identifier__c DESC NULLS LAST
                LIMIT 1
            ];
            
            if (!brandings.isEmpty()) {
                App_Branding__c selected = brandings[0];
                if (selected.Primary_Color__c != null) {
                    colors.put('brandColor', selected.Primary_Color__c);
                }
                colors.put('brandingName', selected.Name);
                return colors;
            }
        } catch (Exception e) {
            System.debug('Error fetching from App_Branding__c: ' + e.getMessage());
        }
        
        // Fallback: get from org theme if no custom branding configured
        colors.put('brandColor', getBrandColorFromOrgTheme());
        return colors;
    }

    /**
     * Get brand color for a specific application
     */
    @AuraEnabled(cacheable=true)
    public static String getBrandColor(String appIdentifier) {
        try {
            // Try custom branding first
            List<App_Branding__c> brandings = [
                SELECT Primary_Color__c 
                FROM App_Branding__c
                WHERE Is_Enabled__c = true
                AND (App_Identifier__c = :appIdentifier OR App_Identifier__c = NULL)
                ORDER BY App_Identifier__c DESC NULLS LAST
                LIMIT 1
            ];
            
            if (!brandings.isEmpty() && brandings[0].Primary_Color__c != null) {
                return brandings[0].Primary_Color__c;
            }
        } catch (Exception e) {
            System.debug('Error fetching App_Branding__c: ' + e.getMessage());
        }
        
        // Fallback to org theme
        return getBrandColorFromOrgTheme();
    }

    /**
     * Get the active branding configuration for an application, including current step.
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, String> getCurrentAppBranding(String appIdentifier) {
        Map<String, String> result = new Map<String, String>();
        try {
            List<App_Branding__c> brandings = [
                SELECT Name, App_Identifier__c, Primary_Color__c, Is_Enabled__c
                FROM App_Branding__c
                WHERE Is_Enabled__c = true
                AND (App_Identifier__c = :appIdentifier OR App_Identifier__c = NULL)
                ORDER BY App_Identifier__c DESC NULLS LAST
                LIMIT 1
            ];
            if (!brandings.isEmpty()) {
                App_Branding__c selected = brandings[0];
                result.put('name', selected.Name);
                result.put('appIdentifier', selected.App_Identifier__c);
                result.put('primaryColor', selected.Primary_Color__c);
                result.put('isEnabled', String.valueOf(selected.Is_Enabled__c));
                return result;
            }
        } catch (Exception e) {
            System.debug('Error fetching current app branding: ' + e.getMessage());
        }
        result.put('primaryColor', getBrandColorFromOrgTheme());
        result.put('isEnabled', 'false');
        return result;
    }

    /**
     * Get all enabled branding configurations.
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getAllBrandings() {
        List<Map<String, String>> result = new List<Map<String, String>>();
        
        try {
            List<App_Branding__c> brandings = [
                SELECT Name, App_Identifier__c, Primary_Color__c, Is_Enabled__c
                FROM App_Branding__c
                WHERE Is_Enabled__c = true
                ORDER BY App_Identifier__c DESC NULLS LAST
            ];
            
            for (App_Branding__c branding : brandings) {
                Map<String, String> item = new Map<String, String>();
                item.put('name', branding.Name);
                item.put('appIdentifier', branding.App_Identifier__c);
                item.put('primaryColor', branding.Primary_Color__c);
                item.put('isEnabled', String.valueOf(branding.Is_Enabled__c));
                result.add(item);
            }
        } catch (Exception e) {
            System.debug('Error fetching all brandings: ' + e.getMessage());
        }
        
        return result;
    }

    /**
     * Get fallback brand color when no custom app branding is configured.
     */
    private static String getBrandColorFromOrgTheme() {
        return '#0070D2';
    }
}