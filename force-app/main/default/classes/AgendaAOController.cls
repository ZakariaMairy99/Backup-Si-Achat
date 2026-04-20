public with sharing class AgendaAOController {

    // --- DTOs ---
    public class CalendarEventDto {
        @AuraEnabled public String Id;
        @AuraEnabled public String title;
        @AuraEnabled public String startDateTime; 
        @AuraEnabled public String dayKey; // YYYY-MM-DD
        @AuraEnabled public String recordTypeDevName;
        @AuraEnabled public String status;
        @AuraEnabled public String cssClass;
        @AuraEnabled public Boolean hasKeys;
        @AuraEnabled public String aoName;
        @AuraEnabled public String aoId;
    }

    public class CommitteeDetailDto {
        @AuraEnabled public Commission_Ouverture__c comite;
        @AuraEnabled public List<MemberDto> members;
    }

    public class MemberDto {
        @AuraEnabled public String name;
        @AuraEnabled public String role;
        @AuraEnabled public String type; // 'Interne' or 'Externe'
        @AuraEnabled public Boolean hasKey;
    }

    // --- MAIN CALENDAR LOAD ---
    @AuraEnabled(cacheable=true)
    public static List<CalendarEventDto> getCommissionsByMonth(Integer month, Integer year, String aoId) {
        List<CalendarEventDto> events = new List<CalendarEventDto>();
        
        Date startDate = Date.newInstance(year, month, 1);
        Integer numberOfDays = Date.daysInMonth(year, month);
        Date endDate = Date.newInstance(year, month, numberOfDays);
        
        // Query buffer
        Date queryStart = startDate.addDays(-7);
        Date queryEnd = endDate.addDays(7);

        String query = 'SELECT Id, Name, Date_Seance__c, Etat_Seance__c, RecordType.DeveloperName, ' + 
                       'Appel_Offres__c, Appel_Offres__r.Name ' +
                       'FROM Commission_Ouverture__c ' +
                       'WHERE Date_Seance__c >= :queryStart AND Date_Seance__c <= :queryEnd ';
        
        if (String.isNotBlank(aoId)) {
            query += 'AND Appel_Offres__c = :aoId ';
        }

        query += 'ORDER BY Date_Seance__c ASC';

        for (Commission_Ouverture__c c : Database.query(query)) {
            CalendarEventDto dto = new CalendarEventDto();
            dto.Id = c.Id;
            dto.title = c.Name;
            
            if (c.Date_Seance__c != null) {
                dto.startDateTime = c.Date_Seance__c.format('yyyy-MM-dd HH:mm:ss');
                Date d = c.Date_Seance__c.date(); 
                String mo = (d.month() < 10 ? '0' : '') + d.month();
                String da = (d.day() < 10 ? '0' : '') + d.day();
                dto.dayKey = d.year() + '-' + mo + '-' + da;
            }

            dto.recordTypeDevName = c.RecordType.DeveloperName;
            dto.status = c.Etat_Seance__c;
            dto.aoName = c.Appel_Offres__r != null ? c.Appel_Offres__r.Name : '';
            dto.aoId = c.Appel_Offres__c;
            
            // CSS Logic
            String rt = (c.RecordType.DeveloperName != null) ? c.RecordType.DeveloperName.toLowerCase() : '';
            if (rt.contains('technique')) dto.cssClass = 'event-pill tech-gradient';
            else if (rt.contains('financier')) dto.cssClass = 'event-pill fin-gradient';
            else if (rt.contains('adjudication')) dto.cssClass = 'event-pill adj-gradient';
            else dto.cssClass = 'event-pill neutral-gradient';

            dto.hasKeys = (c.Etat_Seance__c == 'Verrouillée' || c.Etat_Seance__c == 'En cours');
            events.add(dto);
        }
        return events;
    }

    // --- MODAL DETAILS (Updated for Contact) ---
    @AuraEnabled
    public static CommitteeDetailDto getCommitteeDetails(String comiteId) {
        CommitteeDetailDto result = new CommitteeDetailDto();
        
        // 1. Fetch Committee Info
        result.comite = [
            SELECT Id, Name, Date_Seance__c, Etat_Seance__c, RecordType.Name, 
                   Appel_Offres__c, Appel_Offres__r.Name
            FROM Commission_Ouverture__c 
            WHERE Id = :comiteId LIMIT 1
        ];

        // 2. Fetch Members (Using Contact)
        result.members = new List<MemberDto>();
        List<Membre_Commission__c> members = [
            SELECT Id, Role__c, hasKeys__c, 
                   Contact_Externe__c, Contact_Externe__r.Name, Contact_Externe__r.FirstName 
            FROM Membre_Commission__c 
            WHERE Commission_Ouverture__c = :comiteId
        ];

        for(Membre_Commission__c m : members) {
            MemberDto md = new MemberDto();
            md.role = m.Role__c;
            md.hasKey = m.hasKeys__c;
            
            if (m.Contact_Externe__c != null) {
                // Combine First and Last Name
                String first = (m.Contact_Externe__r.FirstName != null) ? m.Contact_Externe__r.FirstName : '';
                String last = (m.Contact_Externe__r.Name != null) ? m.Contact_Externe__r.Name : '';
                md.name = (first + ' ' + last).trim();
                md.type = 'Externe';
            }
            result.members.add(md);
        }

        return result;
    }
}