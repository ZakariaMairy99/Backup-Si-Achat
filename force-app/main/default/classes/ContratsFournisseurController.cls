public with sharing class ContratsFournisseurController {

    // ─── WRAPPERS (Données envoyées au LWC) ──────────────────────────────────
    public class ContratWrapper {
        @AuraEnabled public String  id                { get; set; }
        @AuraEnabled public String  name              { get; set; } // Numéro
        @AuraEnabled public String  title             { get; set; }
        @AuraEnabled public String  statut            { get; set; } // Formule
        @AuraEnabled public String  statusApproval    { get; set; } // Picklist
        @AuraEnabled public Date    dateDebut         { get; set; }
        @AuraEnabled public Date    dateFin           { get; set; }
        @AuraEnabled public Decimal montantTotal      { get; set; }
        @AuraEnabled public Decimal montantTTCFacture { get; set; }
        @AuraEnabled public Decimal montantRestant    { get; set; }
        @AuraEnabled public Integer nbrJoursExpiration { get; set; }
        @AuraEnabled public Decimal holdbackPercent   { get; set; }
        @AuraEnabled public String  currencyCode      { get; set; }
        @AuraEnabled public String  computedStatus    { get; set; }
        @AuraEnabled public Decimal consumedPercent   { get; set; }
        @AuraEnabled public List<LigneWrapper> lignes { get; set; }
    }

    public class LigneWrapper {
        @AuraEnabled public String  id                { get; set; }
        @AuraEnabled public String  name              { get; set; }
        @AuraEnabled public String  description       { get; set; }
        @AuraEnabled public String  statut            { get; set; }
        @AuraEnabled public Decimal montantHT         { get; set; }
        @AuraEnabled public Decimal montantTTC        { get; set; }
        @AuraEnabled public Decimal montantTTCFacture { get; set; }
        @AuraEnabled public Decimal montantRestant    { get; set; }
        @AuraEnabled public String  currencyCode      { get; set; }
        // Champs optionnels demandés par le JS
        @AuraEnabled public Boolean recurrent         { get; set; }
        @AuraEnabled public Boolean isAvance          { get; set; }
        @AuraEnabled public String  categorieArticle  { get; set; }
    }

    public class KpiWrapper {
        @AuraEnabled public Integer totalContrats { get; set; }
        @AuraEnabled public Integer actifs { get; set; }
        @AuraEnabled public Integer expirentBientot { get; set; }
        @AuraEnabled public Integer expires { get; set; }
        @AuraEnabled public Integer enAttente { get; set; }
    }

    // ─── MÉTHODES LWC ────────────────────────────────────────────────────────

    @AuraEnabled(cacheable=true)
    public static String getCurrentUserFournisseurId() {
        Id fournisseurId = getEffectiveFournisseurId();
        return fournisseurId != null ? (String) fournisseurId : null;
    }

    @AuraEnabled(cacheable=true)
    public static KpiWrapper getKpis(Id fournisseurId) {
        KpiWrapper kpi = new KpiWrapper();
        kpi.totalContrats = 0;
        kpi.actifs = 0;
        kpi.expirentBientot = 0;
        kpi.expires = 0;
        kpi.enAttente = 0;

        Id effectiveFournisseurId = fournisseurId != null ? fournisseurId : getEffectiveFournisseurId();
        if (effectiveFournisseurId == null) return kpi;

        for (Contract__c c : queryRawContrats(effectiveFournisseurId, null)) {
            kpi.totalContrats++;
            String st = computeStatus(c);
            if (st == 'active')  kpi.actifs++;
            else if (st == 'soon')    kpi.expirentBientot++;
            else if (st == 'expired') kpi.expires++;
            else if (st == 'pending') kpi.enAttente++;
        }
        return kpi;
    }

    @AuraEnabled(cacheable=true)
    public static List<ContratWrapper> getContrats(Id fournisseurId, String statusFilter, String searchTerm) {
        List<ContratWrapper> results = new List<ContratWrapper>();

        Id effectiveFournisseurId = fournisseurId != null ? fournisseurId : getEffectiveFournisseurId();
        if (effectiveFournisseurId == null) return results;

        List<Contract__c> contrats = queryRawContrats(effectiveFournisseurId, searchTerm);
        Set<Id> contratIds = new Map<Id, Contract__c>(contrats).keySet();
        Map<Id, List<ContractLine__c>> lignesByContrat = getLignesMap(contratIds);

        for (Contract__c c : contrats) {
            String cStatus = computeStatus(c);
            if (statusFilter != 'all' && cStatus != statusFilter) continue;
            results.add(buildWrapper(c, cStatus, lignesByContrat.get(c.Id)));
        }
        return results;
    }

    @AuraEnabled(cacheable=true)
    public static ContratWrapper getContratDetail(Id contratId) {
        List<Contract__c> records = [
            SELECT Id, Name, Title__c, ContractStatus__c, Status__c, ContractStartDate__c, 
                   EffectiveEndDate__c, ExpirationDate__c, TotalAmountOfContract__c, 
                   TotalTTCAmountInvoiced__c, RemainingDecompteAmount__c, NbrOfDaysToContractExpDate__c,
                   Holdback__c, CurrencyIsoCode
            FROM Contract__c WHERE Id = :contratId LIMIT 1
        ];
        records = secureRecords(records);
        if (records.isEmpty()) return null;

        Contract__c c = records[0];
        return buildWrapper(c, computeStatus(c), getLignesMap(new Set<Id>{c.Id}).get(c.Id));
    }

    // ─── LOGIQUE INTERNE ─────────────────────────────────────────────────────

    private static Id getEffectiveFournisseurId() {
        Id userId = UserInfo.getUserId();
        
        User currentUser = [
            SELECT Id, AccountId, ContactId, Contact.AccountId, Contact.Id, Contact.Account.Name, Profile.Name
            FROM User
            WHERE Id = :userId
            LIMIT 1
        ];

        // Stratégie 1: Via Contact.AccountId (portail utilisateurs fournisseur)
        if (currentUser.ContactId != null) {
            Contact c = [
                SELECT Id, AccountId, Account.Name 
                FROM Contact 
                WHERE Id = :currentUser.ContactId 
                LIMIT 1
            ];
            
            if (c.AccountId != null) {
                return c.AccountId;
            }
        }

        // Stratégie 2: Via User.AccountId (fallback)
        if (currentUser.AccountId != null) {
            return currentUser.AccountId;
        }

        // Stratégie 3: Admin fallback pour les tests
        if (currentUser.Profile.Name == 'System Administrator') {
            List<Contract__c> seed = [
                SELECT NomFournisseur__c, NomFournisseur__r.Name
                FROM Contract__c
                WHERE NomFournisseur__c != null
                LIMIT 1
            ];
            if (!seed.isEmpty()) {
                return seed[0].NomFournisseur__c;
            }
        }

        return null;
    }

    private static List<Contract__c> queryRawContrats(Id fId, String search) {
        String query = 'SELECT Id, Name, Title__c, ContractStatus__c, Status__c, ContractStartDate__c, EffectiveEndDate__c, ExpirationDate__c, ' +
                       'TotalAmountOfContract__c, TotalTTCAmountInvoiced__c, RemainingDecompteAmount__c, NbrOfDaysToContractExpDate__c, ' +
                       'Holdback__c, CurrencyIsoCode ' +
                       'FROM Contract__c WHERE NomFournisseur__c = :fId ';
        
        if (String.isNotBlank(search)) {
            String key = '%' + search + '%';
            query += ' AND (Name LIKE :key OR Title__c LIKE :key) ';
        }
        query += ' ORDER BY ContractStartDate__c DESC';
        
        return secureRecords(Database.query(query));
    }

    private static Map<Id, List<ContractLine__c>> getLignesMap(Set<Id> ids) {
        Map<Id, List<ContractLine__c>> m = new Map<Id, List<ContractLine__c>>();
        List<ContractLine__c> lines = [
            SELECT Id, Name, CompleteDescription__c, Status__c, HTAmount__c, TTCAmount__c, 
                   TTCAmountInvoiced__c, TTCAmountNotInvoiced__c, CurrencyIsoCode, Contract__c,
                   Recurrent__c, isAvance__c, ProductCategory__c
            FROM ContractLine__c WHERE Contract__c IN :ids
        ];
        for (ContractLine__c l : secureLines(lines)) {
            if (!m.containsKey(l.Contract__c)) m.put(l.Contract__c, new List<ContractLine__c>());
            m.get(l.Contract__c).add(l);
        }
        return m;
    }

    private static ContratWrapper buildWrapper(Contract__c c, String cStat, List<ContractLine__c> lines) {
        ContratWrapper w = new ContratWrapper();
        w.id = c.Id; w.name = c.Name; w.title = c.Title__c;
        w.statut = c.ContractStatus__c; w.statusApproval = c.Status__c;
        w.dateDebut = c.ContractStartDate__c; w.dateFin = c.EffectiveEndDate__c;
        w.montantTotal = c.TotalAmountOfContract__c; w.montantTTCFacture = c.TotalTTCAmountInvoiced__c;
        w.montantRestant = c.RemainingDecompteAmount__c; w.currencyCode = c.CurrencyIsoCode;
        w.holdbackPercent = c.Holdback__c; w.computedStatus = cStat;
        w.nbrJoursExpiration = c.NbrOfDaysToContractExpDate__c != null ? Integer.valueOf(c.NbrOfDaysToContractExpDate__c) : null;

        if (c.TotalAmountOfContract__c > 0) {
            w.consumedPercent = ((c.TotalTTCAmountInvoiced__c / c.TotalAmountOfContract__c) * 100).setScale(1, RoundingMode.HALF_UP);
        }

        w.lignes = new List<LigneWrapper>();
        if (lines != null) {
            for (ContractLine__c l : lines) {
                LigneWrapper lw = new LigneWrapper();
                lw.id = l.Id; lw.name = l.Name; lw.description = l.CompleteDescription__c;
                lw.statut = l.Status__c; lw.montantHT = l.HTAmount__c; lw.montantTTC = l.TTCAmount__c;
                lw.montantTTCFacture = l.TTCAmountInvoiced__c; lw.montantRestant = l.TTCAmountNotInvoiced__c;
                lw.currencyCode = l.CurrencyIsoCode; lw.recurrent = l.Recurrent__c; 
                lw.isAvance = l.isAvance__c; lw.categorieArticle = l.ProductCategory__c;
                w.lignes.add(lw);
            }
        }
        return w;
    }

    private static String computeStatus(Contract__c c) {
        if (c.Status__c != 'Approuvé') return 'pending';
        Date endD = c.EffectiveEndDate__c != null ? c.EffectiveEndDate__c : c.ExpirationDate__c;
        if (endD == null) return 'active';
        if (endD < Date.today()) return 'expired';
        if (endD <= Date.today().addDays(30)) return 'soon';
        return 'active';
    }

    // Sécurisation générique
    private static List<Contract__c> secureRecords(List<Contract__c> r) {
        return (List<Contract__c>) Security.stripInaccessible(AccessType.READABLE, r).getRecords();
    }
    private static List<ContractLine__c> secureLines(List<ContractLine__c> r) {
        return (List<ContractLine__c>) Security.stripInaccessible(AccessType.READABLE, r).getRecords();
    }
}