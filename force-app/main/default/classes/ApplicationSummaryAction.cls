/**
 * Agentforce action: returns the key facts of a loan application for an underwriter.
 * Reads Loan_Application__c in user mode. Prepares information only; makes no decision.
 */
public with sharing class ApplicationSummaryAction {

    /**
     * Looks up each requested loan application and returns its key fields.
     * @param requests One request per application name
     * @return One response per request, in the same order
     */
    @InvocableMethod(
        label='Get Loan Application Summary'
        description='Returns loan type, amount, credit score, debt to income, missing documents, risk rating and status for a loan application name such as LA-0004.'
        category='Underwriter Assist'
    )
    public static List<Response> execute(List<Request> requests) {
        List<Response> responses = new List<Response>();
        if (requests == null || requests.isEmpty()) {
            return responses;
        }
        List<String> rawNames = new List<String>();
        for (Request req : requests) {
            rawNames.add(req?.applicationName);
        }
        Map<String, Loan_Application__c> applicationsByName;
        try {
            applicationsByName = LoanApplicationSelector.getByNames(LoanApplicationSelector.normalize(rawNames));
        } catch (Exception e) {
            for (Request req : requests) {
                responses.add(failure('Could not read loan applications: ' + e.getMessage(), e.getTypeName()));
            }
            return responses;
        }
        for (Request req : requests) {
            responses.add(buildResponse(req?.applicationName, applicationsByName));
        }
        return responses;
    }

    private static Response buildResponse(String rawName, Map<String, Loan_Application__c> applicationsByName) {
        if (String.isBlank(rawName)) {
            return failure('No loan application name was given.', 'MISSING_INPUT');
        }
        Loan_Application__c application = applicationsByName.get(rawName.trim().toUpperCase());
        if (application == null) {
            return failure('No loan application named ' + rawName.trim() + ' was found.', 'NOT_FOUND');
        }
        Response res = new Response();
        res.isSuccess = true;
        res.applicationName = application.Name;
        res.loanType = application.Loan_Type__c;
        res.loanAmount = application.Loan_Amount__c;
        res.creditScore = application.Credit_Score__c;
        res.debtToIncome = application.Debt_To_Income__c;
        res.missingDocuments = String.isBlank(application.Missing_Documents__c) ? 'None' : application.Missing_Documents__c;
        res.riskRating = application.Risk_Rating__c;
        res.status = application.Status__c;
        return res;
    }

    private static Response failure(String message, String type) {
        Response res = new Response();
        res.isSuccess = false;
        res.errorMessage = message;
        res.errorType = type;
        return res;
    }

    /** Input for one lookup. */
    public class Request {
        @InvocableVariable(label='Application Name' description='Loan application name, for example LA-0004' required=true)
        public String applicationName;
    }

    /** Key facts of one loan application, or the reason it could not be read. */
    public class Response {
        @InvocableVariable(label='Success' description='True when the application was found')
        public Boolean isSuccess;
        @InvocableVariable(label='Error Message' description='Why the lookup failed')
        public String errorMessage;
        @InvocableVariable(label='Error Type' description='Failure category')
        public String errorType;
        @InvocableVariable(label='Application Name' description='Loan application name')
        public String applicationName;
        @InvocableVariable(label='Loan Type' description='Type of loan')
        public String loanType;
        @InvocableVariable(label='Loan Amount' description='Requested amount in the org currency')
        public Decimal loanAmount;
        @InvocableVariable(label='Credit Score' description='Applicant credit score')
        public Decimal creditScore;
        @InvocableVariable(label='Debt To Income' description='Debt to income ratio as a percent, for example 47.9')
        public Decimal debtToIncome;
        @InvocableVariable(label='Missing Documents' description='Documents still missing, or None')
        public String missingDocuments;
        @InvocableVariable(label='Risk Rating' description='Low, Medium or High')
        public String riskRating;
        @InvocableVariable(label='Status' description='Application status')
        public String status;
    }
}
