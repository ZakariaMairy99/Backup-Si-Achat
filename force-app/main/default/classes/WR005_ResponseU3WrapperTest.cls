/**
 * @author D&A TECHNOLOGIES
 * @date 2026
 * @description Test class for WR005_ResponseU3Wrapper wrapper class
 */
@isTest
public with sharing class WR005_ResponseU3WrapperTest {

    static User testUser;
    static {
        testUser = TestFactoryDefaults.createAdminUser('TestUserWR005', TestFactoryDefaults.getProfileAdminId());
        insert testUser;
    }

    // -------------------------------------------------------
    // TEST 1 : Constructeur par défaut — FH initialisé, Errors null
    // -------------------------------------------------------
    @IsTest
    public static void defaultConstructorTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR005_ResponseU3Wrapper wrapper = new WR005_ResponseU3Wrapper();
            Test.stopTest();

            System.assertNotEquals(null, wrapper.FH);
            System.assertEquals(null, wrapper.Errors);
            System.assertEquals('FH', wrapper.FH.recordTypeIndicator);
            System.debug('>>> FH.recordTypeIndicator : ' + wrapper.FH.recordTypeIndicator);
        }
    }

    // -------------------------------------------------------
    // TEST 2 : Constructeur avec liste d'erreurs
    // -------------------------------------------------------
    @IsTest
    public static void errorConstructorTest() {
        System.runAs(testUser) {
            List<WR005_ResponseU3Wrapper.Error> errors = new List<WR005_ResponseU3Wrapper.Error>{
                new WR005_ResponseU3Wrapper.Error('ERR001', 'Erreur de traitement'),
                new WR005_ResponseU3Wrapper.Error('ERR002', 'Champ obligatoire manquant')
            };

            Test.startTest();
            WR005_ResponseU3Wrapper wrapper = new WR005_ResponseU3Wrapper(errors);
            Test.stopTest();

            System.assertEquals(2,       wrapper.Errors.size());
            System.assertEquals('ERR001', wrapper.Errors[0].codeError);
            System.assertEquals('Erreur de traitement', wrapper.Errors[0].msgError);
            System.assertEquals('ERR002', wrapper.Errors[1].codeError);
            System.debug('>>> Errors : ' + wrapper.Errors);
        }
    }

    // -------------------------------------------------------
    // TEST 3 : Classe Error — constructeur et champs
    // -------------------------------------------------------
    @IsTest
    public static void errorClassTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR005_ResponseU3Wrapper.Error err = new WR005_ResponseU3Wrapper.Error('ERR999', 'Message test');
            Test.stopTest();

            System.assertEquals('ERR999',       err.codeError);
            System.assertEquals('Message test', err.msgError);
            System.debug('>>> Error : ' + err.codeError + ' - ' + err.msgError);
        }
    }

    // -------------------------------------------------------
    // TEST 4 : FH_Wrapper — constructeur par défaut
    // fileSendingDate initialisé avec la date du jour
    // -------------------------------------------------------
    @IsTest
    public static void fhWrapperDefaultConstructorTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR005_ResponseU3Wrapper.FH_Wrapper fh = new WR005_ResponseU3Wrapper.FH_Wrapper();
            Test.stopTest();

            System.assertEquals('FH', fh.recordTypeIndicator);
            System.assertNotEquals(null, fh.fileSendingDate);
            System.assertEquals(8, fh.fileSendingDate.length()); // format YYYYMMdd = 8 chars
            System.debug('>>> FH.fileSendingDate : ' + fh.fileSendingDate);
        }
    }

    // -------------------------------------------------------
    // TEST 5 : FH_Wrapper — affecte et lit les champs
    // -------------------------------------------------------
    @IsTest
    public static void fhWrapperSetFieldsTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR005_ResponseU3Wrapper.FH_Wrapper fh = new WR005_ResponseU3Wrapper.FH_Wrapper();
            fh.feederCode              = '01';
            fh.feederCountryCode       = 'MA';
            fh.copernicInterfaceNumber = '003';
            fh.countOfDataRecords      = '10';
            fh.countOfDocumentHeaders  = '5';
            fh.totalAmountOfLines      = '1000.00';
            fh.totalAmountForCreditSign = '-500.00';
            fh.totalAmountForDebitSign  = '500.00';
            Test.stopTest();

            System.assertEquals('01',      fh.feederCode);
            System.assertEquals('MA',      fh.feederCountryCode);
            System.assertEquals('003',     fh.copernicInterfaceNumber);
            System.assertEquals('10',      fh.countOfDataRecords);
            System.assertEquals('5',       fh.countOfDocumentHeaders);
            System.assertEquals('1000.00', fh.totalAmountOfLines);
            System.debug('>>> FH fields OK');
        }
    }

    // -------------------------------------------------------
    // TEST 6 : FH_Wrapper — liste de DH
    // -------------------------------------------------------
    @IsTest
    public static void fhWrapperDHListTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR005_ResponseU3Wrapper.FH_Wrapper fh = new WR005_ResponseU3Wrapper.FH_Wrapper();
            WR005_ResponseU3Wrapper.DH_Wrapper dh = new WR005_ResponseU3Wrapper.DH_Wrapper();
            fh.DH = new List<WR005_ResponseU3Wrapper.DH_Wrapper>{ dh };
            Test.stopTest();

            System.assertEquals(1,    fh.DH.size());
            System.assertEquals('DH', fh.DH[0].recordTypeIndicator);
            System.debug('>>> FH.DH size : ' + fh.DH.size());
        }
    }

    // -------------------------------------------------------
    // TEST 7 : DH_Wrapper — constructeur par défaut
    // -------------------------------------------------------
    @IsTest
    public static void dhWrapperDefaultConstructorTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR005_ResponseU3Wrapper.DH_Wrapper dh = new WR005_ResponseU3Wrapper.DH_Wrapper();
            Test.stopTest();

            System.assertEquals('DH', dh.recordTypeIndicator);
            System.assertEquals(null, dh.documentType);
            System.assertEquals(null, dh.headerText);
            System.debug('>>> DH.recordTypeIndicator : ' + dh.recordTypeIndicator);
        }
    }

    // -------------------------------------------------------
    // TEST 8 : DH_Wrapper — affecte et lit les champs
    // -------------------------------------------------------
    @IsTest
    public static void dhWrapperSetFieldsTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR005_ResponseU3Wrapper.DH_Wrapper dh = new WR005_ResponseU3Wrapper.DH_Wrapper();
            dh.documentType                      = 'KT';
            dh.headerText                        = 'Landon50AXA';
            dh.referenceKey                      = '5020031930609530';
            dh.companyCode                       = 'GB41';
            dh.postingDate                       = '20260101';
            dh.documentDate                      = '20260101';
            dh.transactionOrDocumentCurrencyCode = 'GBP';
            dh.companyCurrencyCode               = 'GBP';
            Test.stopTest();

            System.assertEquals('KT',           dh.documentType);
            System.assertEquals('Landon50AXA',  dh.headerText);
            System.assertEquals('5020031930609530', dh.referenceKey);
            System.assertEquals('GB41',         dh.companyCode);
            System.assertEquals('GBP',          dh.transactionOrDocumentCurrencyCode);
            System.debug('>>> DH fields OK');
        }
    }

    // -------------------------------------------------------
    // TEST 9 : DL_Wrapper — constructeur avec dataFlwo
    // -------------------------------------------------------
    @IsTest
    public static void dlWrapperConstructorTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR005_ResponseU3Wrapper.DL_Wrapper dl = new WR005_ResponseU3Wrapper.DL_Wrapper('GTPSSAP_AC');
            Test.stopTest();

            System.assertEquals('DL',         dl.recordTypeIndicator);
            System.assertEquals('GTPSSAP_AC', dl.dataFlwo);
            System.debug('>>> DL.dataFlwo : ' + dl.dataFlwo);
        }
    }

    // -------------------------------------------------------
    // TEST 10 : DL_Wrapper — affecte et lit les champs principaux
    // -------------------------------------------------------
    @IsTest
    public static void dlWrapperSetFieldsTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR005_ResponseU3Wrapper.DL_Wrapper dl = new WR005_ResponseU3Wrapper.DL_Wrapper('GTPSSAP_AC');
            dl.item                      = '1';
            dl.dataGroupIndicator        = 'K2';
            dl.glAccount                 = '400000';
            dl.vendorNo                  = '2000000001';
            dl.vendorName1               = 'Fournisseur Test';
            dl.vendorCountry             = 'MA';
            dl.transactionCurrencyAmount = '-1000.00';
            dl.paymentMethod             = 'T';
            Test.stopTest();

            System.assertEquals('1',          dl.item);
            System.assertEquals('K2',         dl.dataGroupIndicator);
            System.assertEquals('2000000001', dl.vendorNo);
            System.assertEquals('MA',         dl.vendorCountry);
            System.assertEquals('-1000.00',   dl.transactionCurrencyAmount);
            System.debug('>>> DL fields OK');
        }
    }

    // -------------------------------------------------------
    // TEST 11 : DH_Wrapper — liste de DL
    // -------------------------------------------------------
    @IsTest
    public static void dhWrapperDLListTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR005_ResponseU3Wrapper.DH_Wrapper dh = new WR005_ResponseU3Wrapper.DH_Wrapper();
            WR005_ResponseU3Wrapper.DL_Wrapper dl1 = new WR005_ResponseU3Wrapper.DL_Wrapper('GTPSSAP_AC');
            dl1.dataGroupIndicator = 'K1';
            WR005_ResponseU3Wrapper.DL_Wrapper dl2 = new WR005_ResponseU3Wrapper.DL_Wrapper('GTPSSAP_AC');
            dl2.dataGroupIndicator = 'S';
            dh.DL = new List<WR005_ResponseU3Wrapper.DL_Wrapper>{ dl1, dl2 };
            Test.stopTest();

            System.assertEquals(2,   dh.DL.size());
            System.assertEquals('K1', dh.DL[0].dataGroupIndicator);
            System.assertEquals('S',  dh.DL[1].dataGroupIndicator);
            System.debug('>>> DH.DL size : ' + dh.DL.size());
        }
    }

    // -------------------------------------------------------
    // TEST 12 : DL_Wrapper — champs fournisseur K2 (One Time Vendor)
    // -------------------------------------------------------
    @IsTest
    public static void dlWrapperVendorK2FieldsTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR005_ResponseU3Wrapper.DL_Wrapper dl = new WR005_ResponseU3Wrapper.DL_Wrapper('GTPSSAP_AC');
            dl.vendorTitle          = 'M';
            dl.vendorName1          = 'Fournisseur Principal';
            dl.vendorName2          = 'Fournisseur Ligne 2';
            dl.vendorName3          = 'Fournisseur Ligne 3';
            dl.vendorName4          = 'Fournisseur Ligne 4';
            dl.vendorStreet         = '180 Rue Test';
            dl.vendorCity           = 'Casablanca';
            dl.vendorPoBox          = 'SK11 8WE';
            dl.vendorPostalCode     = '20000';
            dl.vendorCountry        = 'MA';
            dl.vendorRegion         = 'Grand Casablanca';
            dl.vendorTaxNumber1     = '12345678901234';
            dl.vendorTaxNumber2     = '98765432109876';
            dl.vendorIban           = 'MA64011519000001205000534921';
            dl.vendorBankAccount    = '309990';
            dl.vendorBankKey        = 'MA';
            dl.vendorBankCountryKey = 'MA';
            dl.vendorBankControlKey = '09';
            dl.vendorVATRegNumber   = 'MA123456789';
            Test.stopTest();

            System.assertEquals('M',                 dl.vendorTitle);
            System.assertEquals('Fournisseur Principal', dl.vendorName1);
            System.assertEquals('Fournisseur Ligne 2',   dl.vendorName2);
            System.assertEquals('Fournisseur Ligne 3',   dl.vendorName3);
            System.assertEquals('Fournisseur Ligne 4',   dl.vendorName4);
            System.assertEquals('180 Rue Test',      dl.vendorStreet);
            System.assertEquals('Casablanca',        dl.vendorCity);
            System.assertEquals('SK11 8WE',          dl.vendorPoBox);
            System.assertEquals('20000',             dl.vendorPostalCode);
            System.assertEquals('MA',                dl.vendorCountry);
            System.assertEquals('MA',                dl.vendorBankKey);
            System.assertEquals('MA',                dl.vendorBankCountryKey);
            System.debug('>>> DL vendor K2 fields OK');
        }
    }

    // -------------------------------------------------------
    // TEST 13 : DL_Wrapper — champs comptables et paiement
    // -------------------------------------------------------
    @IsTest
    public static void dlWrapperAccountingFieldsTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR005_ResponseU3Wrapper.DL_Wrapper dl = new WR005_ResponseU3Wrapper.DL_Wrapper('GTPSSAP_AC');
            dl.itemText                         = 'Landon50AXA';
            dl.costCenter                       = 'CC001';
            dl.internalOrder                    = 'IO001';
            dl.businessArea                     = 'BA001';
            dl.profitCenter                     = 'PC001';
            dl.segment                          = 'SEG001';
            dl.assignment                       = 'ASSIGN001';
            dl.vatCode                          = 'V10';
            dl.transactionType                  = 'F15';
            dl.referenceKey1                    = 'Landon50AXA';
            dl.referenceKey2                    = 'TP0009934';
            dl.referenceKey3                    = 'TP0009934';
            dl.assetNumber                      = 'ASSET001';
            dl.assetSubnumber                   = 'SUB001';
            dl.baselineDateForDueDateCalculation = '20260101';
            dl.termsOfPaymentKey                = '1';
            dl.paymentBlockKey                  = 'A';
            dl.bankCreditPartner                = 'BCP001';
            dl.partnerBank                      = 'PB001';
            dl.indicatorForWithholdingTaxType   = 'W1';
            dl.withholdingTaxCode               = 'WT01';
            dl.withholdingTaxBaseAmount         = '1000.00';
            dl.withholdingTaxAmount             = '100.00';
            dl.taxBaseAmountInDocumentCurrency  = '1000.00';
            dl.taxAmountInDocumentCurrency      = '-50.00';
            dl.transactionCurrencyAmount        = '-1000.00';
            dl.companyCurrencyAmount            = '-1000.00';
            Test.stopTest();

            System.assertEquals('Landon50AXA', dl.itemText);
            System.assertEquals('CC001',       dl.costCenter);
            System.assertEquals('IO001',       dl.internalOrder);
            System.assertEquals('BA001',       dl.businessArea);
            System.assertEquals('PC001',       dl.profitCenter);
            System.assertEquals('SEG001',      dl.segment);
            System.assertEquals('V10',         dl.vatCode);
            System.assertEquals('F15',         dl.transactionType);
            System.assertEquals('Landon50AXA', dl.referenceKey1);
            System.assertEquals('TP0009934',   dl.referenceKey2);
            System.assertEquals('TP0009934',   dl.referenceKey3);
            System.assertEquals('W1',          dl.indicatorForWithholdingTaxType);
            System.assertEquals('WT01',        dl.withholdingTaxCode);
            System.assertEquals('1000.00',     dl.withholdingTaxBaseAmount);
            System.assertEquals('-50.00',      dl.taxAmountInDocumentCurrency);
            System.assertEquals('-1000.00',    dl.transactionCurrencyAmount);
            System.debug('>>> DL accounting fields OK');
        }
    }

    // -------------------------------------------------------
    // TEST 14 : DH_Wrapper — champs restants
    // -------------------------------------------------------
    @IsTest
    public static void dhWrapperRemainingFieldsTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR005_ResponseU3Wrapper.DH_Wrapper dh = new WR005_ResponseU3Wrapper.DH_Wrapper();
            dh.ledgerGroup          = 'LG01';
            dh.translationDate      = '20260101';
            Test.stopTest();

            System.assertEquals('LG01',     dh.ledgerGroup);
            System.assertEquals('20260101', dh.translationDate);
            System.debug('>>> DH remaining fields OK');
        }
    }

    // -------------------------------------------------------
    // TEST 15 : Scénario complet FH > DH > DL
    // -------------------------------------------------------
    @IsTest
    public static void fullStructureTest() {
        System.runAs(testUser) {
            Test.startTest();
            WR005_ResponseU3Wrapper wrapper = new WR005_ResponseU3Wrapper();

            WR005_ResponseU3Wrapper.DH_Wrapper dh = new WR005_ResponseU3Wrapper.DH_Wrapper();
            dh.companyCode  = 'MA01';
            dh.documentType = 'KT';

            WR005_ResponseU3Wrapper.DL_Wrapper dl = new WR005_ResponseU3Wrapper.DL_Wrapper('GTPSSAP_AC');
            dl.dataGroupIndicator = 'K1';
            dl.vendorNo           = '2000000001';
            dh.DL = new List<WR005_ResponseU3Wrapper.DL_Wrapper>{ dl };

            wrapper.FH.DH = new List<WR005_ResponseU3Wrapper.DH_Wrapper>{ dh };
            Test.stopTest();

            System.assertEquals(1,    wrapper.FH.DH.size());
            System.assertEquals(1,    wrapper.FH.DH[0].DL.size());
            System.assertEquals('K1', wrapper.FH.DH[0].DL[0].dataGroupIndicator);
            System.assertEquals('2000000001', wrapper.FH.DH[0].DL[0].vendorNo);
            System.debug('>>> Structure complète FH > DH > DL OK');
        }
    }
}