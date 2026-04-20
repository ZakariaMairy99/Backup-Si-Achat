public with sharing class CustomLoginController {
    
    @AuraEnabled
    public static String loginUser(String username, String password, String startUrl) {
        try {
            if (String.isBlank(username) || String.isBlank(password)) {
                throw new AuraHandledException('Veuillez saisir votre identifiant et votre mot de passe.');
            }

            ApexPages.PageReference lgn = Site.login(username, password, startUrl);
            
            if (lgn != null) {
                return lgn.getUrl();
            } else {

                throw new AuraHandledException('Identifiant ou mot de passe incorrect.');
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}