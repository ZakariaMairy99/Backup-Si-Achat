public with sharing class AppAssignmentController {



    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getApps() {
        List<Map<String, String>> options = new List<Map<String, String>>();
        List<AppMenuItem> menuItems = [
            SELECT ApplicationId, Label, LogoUrl
            FROM AppMenuItem
            WHERE Type = 'TabSet' AND IsAccessible = true
            // AND Label LIKE '%SI %'
            AND Label LIKE '%test%'
            ORDER BY Label ASC
        ];

        // Map AppDefinition descriptions
        Set<String> durableIds = new Set<String>();
        for (AppMenuItem app : menuItems) {
            if (app.ApplicationId == null) continue;
            String appIdStr = String.valueOf(app.ApplicationId);
            durableIds.add(appIdStr.length() >= 15 ? appIdStr.substring(0, 15) : appIdStr);
        }

        Map<String, String> descriptionByDurableId = new Map<String, String>();
        if (!durableIds.isEmpty()) {
            for (AppDefinition appDef : [
                SELECT DurableId, Description
                FROM AppDefinition
                WHERE DurableId IN :durableIds
            ]) {
                descriptionByDurableId.put(appDef.DurableId, appDef.Description);
            }
        }

        for (AppMenuItem app : menuItems) {
            String appIdStr = String.valueOf(app.ApplicationId);
            String durableId = appIdStr.length() >= 15 ? appIdStr.substring(0, 15) : appIdStr;
            options.add(new Map<String, String>{
                'label' => app.Label,
                'value' => app.ApplicationId,
                'logo' => app.LogoUrl,
                'description' => String.isNotBlank(descriptionByDurableId.get(durableId))
                    ? descriptionByDurableId.get(durableId)
                    : 'Aucune description'
            });
        }
        return options;
    }

    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getProfiles() {
        List<Map<String, String>> options = new List<Map<String, String>>();
        for (Profile p : [SELECT Id, Name FROM Profile ORDER BY Name]) {
            options.add(new Map<String, String>{'label' => p.Name, 'value' => p.Id});
        }
        return options;
    }



    @AuraEnabled
    public static List<String> getExistingProfileAssignments(Id appId) {
        List<String> assignedProfileIds = new List<String>();
        for (SetupEntityAccess sea : [SELECT Parent.ProfileId FROM SetupEntityAccess 
                                      WHERE SetupEntityId = :appId 
                                      AND Parent.IsOwnedByProfile = true]) {
            if (sea.Parent.ProfileId != null) {
                assignedProfileIds.add(sea.Parent.ProfileId);
            }
        }
        return assignedProfileIds;
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, Integer> getProfileAssignmentCounts(List<Id> appIds) {
        Map<String, Integer> countsByApp = new Map<String, Integer>();
        if (appIds == null || appIds.isEmpty()) {
            return countsByApp;
        }

        for (Id appId : appIds) {
            countsByApp.put(String.valueOf(appId), 0);
        }

        for (AggregateResult ar : [
            SELECT SetupEntityId appId, COUNT(Id) total
            FROM SetupEntityAccess
            WHERE SetupEntityId IN :appIds
            AND Parent.IsOwnedByProfile = true
            GROUP BY SetupEntityId
        ]) {
            String appId = String.valueOf((Id) ar.get('appId'));
            Integer total = Integer.valueOf(String.valueOf(ar.get('total')));
            countsByApp.put(appId, total);
        }

        return countsByApp;
    }

    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getAppBrandings() {
        List<Map<String, String>> result = new List<Map<String, String>>();
        for (App_Branding__c branding : [
            SELECT Id, Name, App_Identifier__c, Primary_Color__c, Is_Enabled__c
            FROM App_Branding__c
            ORDER BY App_Identifier__c NULLS LAST, Name
        ]) {
            result.add(new Map<String, String>{
                'id' => String.valueOf(branding.Id),
                'name' => branding.Name,
                'appIdentifier' => branding.App_Identifier__c,
                'primaryColor' => branding.Primary_Color__c,
                'isEnabled' => String.valueOf(branding.Is_Enabled__c)
            });
        }
        return result;
    }

    @AuraEnabled
    public static Id saveAppBranding(Id brandingId, String name, String appIdentifier, String primaryColor, Boolean isEnabled) {
        App_Branding__c branding;
        if (brandingId != null) {
            branding = [SELECT Id FROM App_Branding__c WHERE Id = :brandingId LIMIT 1];
        } else {
            branding = new App_Branding__c();
        }
        branding.Name = name;
        branding.App_Identifier__c = appIdentifier;
        branding.Primary_Color__c = primaryColor;
        branding.Is_Enabled__c = isEnabled;
        upsert branding;
        return branding.Id;
    }

    @AuraEnabled
    public static void deployAppConfig(Id appId, List<Id> profileIds) {
        try {
            Set<Id> newProfileIds = new Set<Id>(profileIds);

            // 1. Query ALL existing profile assignments for this application
            List<SetupEntityAccess> existingAccess = [SELECT Id, Parent.ProfileId 
                                                      FROM SetupEntityAccess 
                                                      WHERE SetupEntityId = :appId 
                                                      AND Parent.IsOwnedByProfile = true];
            
            List<SetupEntityAccess> toDelete = new List<SetupEntityAccess>();
            Set<Id> alreadyAssignedProfileIds = new Set<Id>();

            // 2. Identify which accesses to DELETE and which to KEEP
            for (SetupEntityAccess sea : existingAccess) {
                if (!newProfileIds.contains(sea.Parent.ProfileId)) {
                    // The profile is no longer in the selected list from LWC -> Delete it
                    toDelete.add(sea);
                } else {
                    // The profile is still selected -> Keep it
                    alreadyAssignedProfileIds.add(sea.Parent.ProfileId);
                }
            }

            // 3. Identify which profiles are entirely NEW
            Set<Id> profilesToInsert = new Set<Id>();
            for (Id profId : newProfileIds) {
                if (!alreadyAssignedProfileIds.contains(profId)) {
                    profilesToInsert.add(profId);
                }
            }

            // 4. Create new accesses only for the NEW profiles
            List<SetupEntityAccess> toInsert = new List<SetupEntityAccess>();
            if (!profilesToInsert.isEmpty()) {
                for (PermissionSet ps : [SELECT Id, ProfileId FROM PermissionSet 
                                         WHERE IsOwnedByProfile = true 
                                         AND ProfileId IN :profilesToInsert]) {
                    toInsert.add(new SetupEntityAccess(
                        ParentId = ps.Id, 
                        SetupEntityId = appId
                    ));
                }
            }
            

            // 5. Execute DML Operations
            if (!toDelete.isEmpty()) {
                delete toDelete;
            }
            if (!toInsert.isEmpty()) {
                insert toInsert;
            }

        } catch (Exception e) {
            throw new AuraHandledException('Erreur de déploiement : ' + e.getMessage());
        }
    }











}