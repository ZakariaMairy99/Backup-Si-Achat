public without sharing class UserProfileController {
    
    @AuraEnabled(cacheable=true)
    public static Map<String, String> getUserDetails() {
        Map<String, String> m = new Map<String, String>();
        try {
            // Requête sécurisée avec les relations Contact et Account
            User u = [SELECT Id, FirstName, LastName, Email, Phone, 
                             Contact.MailingStreet, Contact.MailingCity, Contact.MailingCountry, 
                             Contact.OtherPhone, Contact.Languages__c, Contact.Timezone__c,
                             Contact.Account.Name, Contact.Account.Phone, 
                             Contact.Account.Website, 
                             Contact.Account.BillingStreet, Contact.Account.BillingCity, 
                             Contact.Account.BillingCountry
                      FROM User 
                      WHERE Id = :UserInfo.getUserId() LIMIT 1];
            
            // Infos Utilisateur
            m.put('FirstName', u.FirstName != null ? u.FirstName : '');
            m.put('LastName', u.LastName != null ? u.LastName : '');
            m.put('Email', u.Email != null ? u.Email : '');
            m.put('Phone', u.Phone != null ? u.Phone : '');

            // Nouveaux champs Contact
            m.put('Street', u.Contact?.MailingStreet != null ? u.Contact.MailingStreet : '');
            m.put('City', u.Contact?.MailingCity != null ? u.Contact.MailingCity : '');
            m.put('Country', u.Contact?.MailingCountry != null ? u.Contact.MailingCountry : '');
            m.put('OtherPhone', u.Contact?.OtherPhone != null ? u.Contact.OtherPhone : '');
            m.put('Languages', u.Contact?.Languages__c != null ? u.Contact.Languages__c : '');
            m.put('Timezone', u.Contact?.Timezone__c != null ? u.Contact.Timezone__c : '');

            // Infos Entreprise
            m.put('CompanyName', u.Contact?.Account?.Name != null ? u.Contact.Account.Name : 'Non renseigné');
            m.put('CompanyPhone', u.Contact?.Account?.Phone != null ? u.Contact.Account.Phone : '');
            m.put('CompanyWebsite', u.Contact?.Account?.Website != null ? u.Contact.Account.Website : '');
            
            String street = u.Contact?.Account?.BillingStreet != null ? u.Contact.Account.BillingStreet : '';
            String city = u.Contact?.Account?.BillingCity != null ? u.Contact.Account.BillingCity : '';
            m.put('FullAddress', street + ' ' + city);

        } catch (Exception e) {
            m.put('error', e.getMessage());
        }
        return m;
    }

    @AuraEnabled
    public static void updateUserDetails(String firstName, String lastName, String phone, 
                                        String street, String city, String country, String otherPhone, String languages, String timezone) {
        try {
            Id userId = UserInfo.getUserId();
            User u = [SELECT ContactId FROM User WHERE Id = :userId LIMIT 1];

            // Mise à jour de l'Utilisateur
            update new User(
                Id = userId,
                FirstName = firstName,
                LastName = lastName,
                Phone = phone
            );

            // Mise à jour du Contact
            if (u.ContactId != null) {
                update new Contact(
                    Id = u.ContactId,
                    FirstName = firstName,
                    LastName = lastName,
                    Phone = phone,
                    MailingStreet = street,
                    MailingCity = city,
                    MailingCountry = country,
                    OtherPhone = otherPhone,
                    Languages__c = languages,
                    Timezone__c = timezone
                );
            }
        } catch (Exception e) {
            throw new AuraHandledException('Erreur de mise à jour : ' + e.getMessage());
        }
    }
}