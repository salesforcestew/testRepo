@isTest
public class AccountTriggerHandlerTest {   
    static final Id SALES_ACCOUNT_RECORD_TYPE = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Enterprise_Account') // The API name of the Sales account
        .getRecordTypeId();
            
    @isTest
    static void coverAccountTriggerHandler() {
        Account account = createAccount();
        Opportunity opportunity = createOpportunity(account);
        
        List<blng__BillingRule__c> billingRules = createBillingRules('blng',1);
        List<blng__TaxRule__c> taxRules = createTaxRules('Tax',1);
        List<blng__RevenueRecognitionRule__c> revRecRules= createRevRecs('RR',1);
        Product2 product = createProduct('test product', 1, billingRules[0].Id, taxRules[0].Id, revRecrules[0].Id, 'Recurring', 'Annual', 'Advance');
        Map<Id, PricebookEntry> pbes = createPricebookEntries(product, false, 1.00, null);
       
        Order order = createOrder(account.Id, opportunity.Id);
        OrderItem item = createOrderProduct(order, product, pbes, false, 2);
        
        createUsageSummary(item,'656457575', account, Date.Today(), Date.Today().addYears(1));
        
        Test.startTest();
            account.Members_Eligible__c = 10;
            account.MembersEligibleBillableStartDate__c = Date.Today();
            account.MembersEligibleBillableEndDate__c = Date.Today().addYears(1);
            update account;
        Test.stopTest();
        List<blng__Usage__c> usage = [Select Id from blng__Usage__c];
        System.assertNotEquals(0,usage.size());
        
    }
    
    @isTest
    static void testWhenDoNotGenerateUsageFlagisTrue_doesNotInsertUsage() {
        Account account = makeAccount();
        account.DoNotGenerateUsage__c = true;
        insert account;

        Opportunity opportunity = createOpportunity(account);

        List<blng__BillingRule__c> billingRules = createBillingRules('blng', 1);
        List<blng__TaxRule__c> taxRules = createTaxRules('Tax', 1);
        List<blng__RevenueRecognitionRule__c> revRecRules = createRevRecs('RR', 1);
        Product2 product = createProduct(
            'test product',
            1,
            billingRules[0].Id,
            taxRules[0].Id,
            revRecrules[0].Id,
            'Recurring',
            'Annual',
            'Advance'
        );
        Map<Id, PricebookEntry> pbes = createPricebookEntries(product, false, 1.00, null);

        Order order = createOrder(account.Id, opportunity.Id);
        OrderItem item = createOrderProduct(order, product, pbes, false, 2);

        createUsageSummary(item, '6564575756', account, Date.Today(), Date.Today().addYears(1));

        Test.startTest();
        account.Members_Eligible__c = 10;
        account.MembersEligibleBillableStartDate__c = Date.Today();
        account.MembersEligibleBillableEndDate__c = Date.Today().addYears(1);
        update account;
        Test.stopTest();
        
        List<blng__Usage__c> usage = [SELECT Id FROM blng__Usage__c];
        
        System.assertEquals(0, usage.size());
    }
    
    @isTest
    static void testWhenMembersEligibleLessThanMinimumMembers_OverridesMembersEligible(){
        Account account = createAccount();
        
        Test.startTest();
            account.ValidateMembersEligible__c = True;
            account.MinimumMembersAsPerContract__c = 6000;
            account.Members_Eligible__c = 5000;
        update account;
        Test.stopTest();
        
        Account insertedAccount = [SELECT Id, Members_Eligible__c FROM Account WHERE Id =: account.Id];
        System.assertEquals(6000,  insertedAccount.Members_Eligible__c);
    }
    
    @isTest
    static void testWhenMembersEligibleGreaterThanMinimumMembers_DoesNotOverrideMembersEligible(){
        Account account = createAccount();
        
        Test.startTest();
            account.ValidateMembersEligible__c = True;
            account.MinimumMembersAsPerContract__c = 6000;
            account.Members_Eligible__c = 7000;
        update account;
        Test.stopTest();
        
        Account insertedAccount = [SELECT Id, Members_Eligible__c FROM Account WHERE Id =: account.Id];
        System.assertEquals(7000,  insertedAccount.Members_Eligible__c);
    }
    
    @isTest
    static void testWhenValidateMembersEligibleIsFalse_DoesNotOverrideMembersEligible(){
        Account account = createAccount();
        
        Test.startTest();
            account.ValidateMembersEligible__c = False;
            account.MinimumMembersAsPerContract__c = 6000;
            account.Members_Eligible__c = 5000;
        update account;
        Test.stopTest();
        
        Account insertedAccount = [SELECT Id, Members_Eligible__c FROM Account WHERE Id =: account.Id];
        System.assertEquals(5000,  insertedAccount.Members_Eligible__c);
    }
    
    /**
     * Makes an Account record.
     *
     */
     static Account makeAccount() {
        Account account = new Account(Name = 'New Account', RecordTypeId = SALES_ACCOUNT_RECORD_TYPE);
        return account;
    }
    
    /**
     * Creates an inserts an Account to the database.
     *
     * @returns `Account` - An Account with all of the necessary pre-filled values.
     */
    static Account createAccount() {
        Account account = new Account(Name = 'New Account', RecordTypeId = SALES_ACCOUNT_RECORD_TYPE);
        insert account;
        return account;
    }
    
    /**
     * Creates and inserts an Opportunity to the database that is associated to the provided account.
     *
     * @param account - An Account to associate to the opportunity.
     *
     * @returns `Opportunity` - An Opportunity with all of the necessary pre-filled values.
     */
    static Opportunity createOpportunity(Account account) {
        Opportunity opportunity = new Opportunity(
            Name = 'Sample Opportunity',
            OwnerId = UserInfo.getUserId(), // Just run the test with the current running user to keep things simple
            AccountId = account.Id,
            StageName = 'Proposing',
            Amount = 100,
            Per_Member_Per_Month__c = 1,
            CloseDate = Date.today().addDays(60)
        );
        insert opportunity;
        return opportunity;
    }
    
    /**
     * Create order records for an opportunity
     * @param  accountId     | Order's account id
     * @param  opportunityId | Opportunity's id
     * @return               | Return a list of orders
     */
    public static Order createOrder(Id accountId, Id opportunityId){
        Order ord = new Order(
            Status = 'Draft',
            AccountId = accountId,
            Pricebook2Id = Test.getStandardPricebookId(),
            EffectiveDate = Date.today(),
            OpportunityId = opportunityId,
            blng__BillingDayOfMonth__c = '1'
        );
        insert ord;
        return ord;
    }
    
    /**
    * Creates the order products records based on the list of products and map of pricebook entries
    * @param  orders    | List of orders to create the order products for
    * @param  products  | List of products to assing the product in the order products
    * @param  pbe       | Map of Product Id and pricebook entry fields
    * @param  randomQty | True when want to use random quantities between 0 and 100 and False when want to use a determined quantity
    * @param  qty       | Qty when the randomQty is False
    * @return           | List of order products (OrderItem)
    */
    public static OrderItem createOrderProduct(Order order, Product2 product, Map<Id, PricebookEntry> pbe, Boolean randomQty, Integer qty){
        OrderItem orderProd = new OrderItem(
            PricebookEntryId = pbe.get(product.Id).Id,
            Product2Id = product.Id,
            UnitPrice = pbe.get(product.Id).UnitPrice,
            ServiceDate = Date.Today(),
            blng__BillingRule__c = product.blng__BillingRule__c ,
            blng__TaxRule__c = product.blng__TaxRule__c ,
            blng__RevenueRecognitionRule__c = product.blng__RevenueRecognitionRule__c ,
            SBQQ__ChargeType__c = product.SBQQ__ChargeType__c,
            SBQQ__BillingFrequency__c = product.SBQQ__BillingFrequency__c,
            SBQQ__BillingType__c = product.SBQQ__BillingType__c,
            SBQQ__DefaultSubscriptionTerm__c = product.SBQQ__SubscriptionTerm__c,
            SBQQ__SubscriptionTerm__c = product.SBQQ__SubscriptionTerm__c,
            OrderId = order.Id,
            Quantity = randomQty ? Decimal.valueOf((Math.random() * 100)) : qty
        );
        
        insert orderProd;
        return orderProd;
    }
    
    /**
     * Creates the product records
     * @param  prefix           | Product name's prefix
     * @param  num              | Quantity of products to be created
     * @param  billingRuleId    | Billing rule Id
     * @param  taxRuleId        | Tax rule Id
     * @param  revRecId         | Rev Rec rule Id
     * @param  chargeType       | Charge Type: One-Time | Recurring
     * @param  billingFrequency | Billing Frequency:  Monthly | Quarterly | Semiannual | Annual | Invoice Plan
     * @param  billingType      | Billing Type: Advance | Arrears
     * @return                  | return a list of product records
     */
    public static Product2 createProduct(String prefix, Integer num, String billingRuleId, String taxRuleId, String revRecId, String chargeType, String billingFrequency, String billingType){
        Product2 product = new Product2(
            Name = prefix + ' ' + num,
            ProductCode = prefix + num,
            IsActive = True,
            blng__BillingRule__c = billingRuleId,
            blng__TaxRule__c = taxRuleId,
            blng__RevenueRecognitionRule__c = revRecId,
            SBQQ__ChargeType__c = chargeType,
            SBQQ__BillingFrequency__c = billingFrequency,
            SBQQ__BillingType__c = billingType,
            SBQQ__SubscriptionTerm__c = chargeType == 'Recurring' ? 12 : null,
            SBQQ__SubscriptionPricing__c  = chargeType == 'Recurring' ? 'Renewable' : null
        );
        insert product;
        return product;
    }
   
    
    /**
     * Creates a pricebook entry for each product passed in the parameter
     * the unit price is a value between 0 and 100
     * @param  products         | List of products to create the pricebooks for
     * @param  randomUnitPrice  | True if the unitprice should be between 0 and 100 or False if would like to use the specified unit price in the param
     * @param  unitPrice        | uses this value if the randomUnitPrice is False, otherwise ignores the param
     * @param  isoCode          | The ISO code of the currency for these price book entries
     * @return                  | return a map of Product Id and the pricebookEntry
     */
    public static Map<Id, PricebookEntry> createPricebookEntries(Product2 product, Boolean randomUnitPrice, Decimal unitPrice, String isoCode){
        Map<Id, PricebookEntry> pricebookEntries = new Map<Id, PricebookEntry>();
        Decimal currentUnitPrice = 0;
        currentUnitPrice = randomUnitPrice ? Decimal.valueOf((Math.random() * 100)) : unitPrice;
        PricebookEntry pbe = new PricebookEntry(
            Product2Id = product.Id,
            Pricebook2Id = Test.getStandardPricebookId(),
            IsActive = true,
            UnitPrice = currentUnitPrice,
            UseStandardPrice = false
        );
        pricebookEntries.put(product.Id, pbe);
        
        insert pricebookEntries.values();
        return pricebookEntries;
    }
    
  
    /**
     * Creates a list of Billing Rules
     * @param  prefix | Billing rule name's prefix 
     * @param  num    | the number of billing rules to be created
     * @return        | return a list of billing rules
     */
    public static List<blng__BillingRule__c> createBillingRules(String prefix, Integer num){
        List<blng__BillingRule__c> billingRules = new List<blng__BillingRule__c>();
        for(Integer i = 0; i<num; i++){
            blng__BillingRule__c billingRule = new blng__BillingRule__c(
                Name = prefix + ' ' + i,
                blng__Active__c = true,
                blng__GenerateInvoices__c = 'Yes',
                blng__InitialBillingTrigger__c = 'Order Product Activation Date'
            );
            billingRules.add(billingRule);
        }
        insert billingRules;
        return billingRules;
    }

    /**
     * Create a list of tax rules
     * @param  prefix | Tax Rule name's prefix
     * @param  num    | Quantity of Tax rules to be created
     * @return        | return a list of tax rules
     */
    public static List<blng__TaxRule__c> createTaxRules(String prefix, Integer num){
        List<blng__TaxRule__c> taxRules = new List<blng__TaxRule__c>();
        for(Integer i=0; i<num; i++){
            blng__TaxRule__c taxRule = new blng__TaxRule__c(
                Name = prefix + ' ' + i,
                blng__Active__c = true
            );
            taxRules.add(taxRule);
        }
        insert taxRules;
        return taxRules;
    }

    /**
     * creates revenue recognition rules records
     * @param  prefix | revenue recognition rule name's prefix
     * @param  num    | amount of rules to be created
     * @return        | return a list of revenue recognition rules
     */
    public static List<blng__RevenueRecognitionRule__c> createRevRecs(String prefix, Integer num){
        List<blng__RevenueRecognitionRule__c> revRecRules = new List<blng__RevenueRecognitionRule__c>();
        for(Integer i=0; i<num; i++){
            blng__RevenueRecognitionRule__c revRecRule = new blng__RevenueRecognitionRule__c(
                Name = prefix + ' ' + i,
                blng__Active__c = true,
                blng__CreateRevenueSchedule__c = 'Yes'
            );
            revRecRules.add(revRecRule);
        }
        insert revRecRules;
        return revRecRules;
    }
    static void createUsageSummary(OrderItem item, String matchingId, Account acc, Date startDate, Date endDate) {
        blng__UsageSummary__c usageSummary = new blng__usageSummary__c(blng__MatchingId__c = matchingId,
        blng__OrderProduct__c = item.Id,
        blng__Account__c = acc.Id,
        blng__SummaryStartDate__c = startDate,
        blng__SummaryEndDate__c = endDate);
        insert usageSummary;
    }
}