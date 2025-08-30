 // SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract Crowdfunding {
    string public name;
    string public description;
    uint256 public goal;
    uint256 public deadline;
    address public owner;
    bool public paused; //suppose you want to stop campaign for some time

    //defines state of a function
    //state of act,suc,fail are at index 0,1,2
    //active-user is able to fund
    //successful-user is able to withdraw
    //failed-try again

    enum CampaignState{Active,Successful,Failed}
    CampaignState public State;

    struct Tier {
        string name;
        uint256 amount;
        uint256 backers;
    }

    struct Backer{
      uint256 totalContribution;
      //map value(index) ,to check if a backer has funded or not(if funded then which tier)
      mapping(uint256=>bool)fundedTier;
    }

//array for storing tiers
    Tier[] public tiers;

//gives info of struct backer
    mapping (address=>Backer)public backers;

    
//modifier so tha we dont need write only owner again and again just call the modifier
    modifier onlyOwner() {
        require(msg.sender == owner, "Not the owner");
        _;
    }
//functions that will work on only open campaign state
    modifier campaignOpen(){
        require(State==CampaignState.Active,"Campaign is not open.");
        _;
    }

    modifier notPaused(){
        require(!paused,"Contract is paused");
        _;
    }
    
    constructor(
        address _owner,
        string memory _name,
        string memory _description,
        uint256 _goal,
        uint256 _durationInDays
    ) {
        name = _name;
        description = _description;
        goal = _goal;
        deadline = block.timestamp + (_durationInDays * 1 days);
        owner = _owner;
        State = CampaignState.Active;
      
    }

//if campaign is active and deadline is reached plus if the balance is greater than 
//amt , it will be either success or failed
//in case of else if deadline is yet not reached- either success or it will remain active

    function checkAndUpdateCampaignState() internal{
        if(State==CampaignState.Active){
            if(block.timestamp>=deadline){
                State=address(this).balance>=goal? CampaignState.Successful:CampaignState.Failed;
            }
            else{
                State=address(this).balance>=goal? CampaignState.Successful:CampaignState.Active;
            }
        }
    }

 //to fund a tier
    function fund(uint256 _tierIndex) public payable campaignOpen notPaused{
        require(_tierIndex < tiers.length, "Invalid tier.");
        require(msg.value == tiers[_tierIndex].amount, "Incorrect amount.");

       tiers[_tierIndex].backers++;
       backers[msg.sender].totalContribution+=msg.value;
       backers[msg.sender].fundedTier[_tierIndex]=true; //if they have funded
       checkAndUpdateCampaignState(); 

    }


    function addTier(
        string memory _name,
        uint256 _amount
    ) public onlyOwner {
        require(_amount > 0, "Amount must be greater than 0.");
        tiers.push(Tier(_name, _amount, 0));
    }

    function removeTier(uint256 _index) public onlyOwner {
        require(_index < tiers.length, "Tier does not exist.");
        tiers[_index] = tiers[tiers.length -1];
        tiers.pop();
    }

//to withdraw from tier
    function withdraw() public onlyOwner {
    checkAndUpdateCampaignState();

    //only be able to withdraw if campaign is successful
    require(State==CampaignState.Successful,"Compaign not successful yet.");

    uint256 balance=address(this).balance;
    require(balance>0,"No balance to withdraw");

    payable(owner).transfer(balance);
    }

    function getContractBalance() public view returns (uint256) {
        return address(this).balance;
    }

    function refund() public{
        checkAndUpdateCampaignState(); //first check if campaign is open or not. If yes then check the balance and see whether to 
        //refund it, if no return statement
      require(State==CampaignState.Failed,"Refunds not available. ");
      uint256 amount=backers[msg.sender].totalContribution; //amount refunded
      require(amount>0,"No Contribution to refund");

      backers[msg.sender].totalContribution=0;
      payable(msg.sender).transfer(amount);

    }
//if a user has funded or not by providing address
    function hasfundedtier(address _backer,uint256 _tierIndex) public view returns (bool){
    return backers[_backer].fundedTier[_tierIndex];
    }
//to get the data of the tier
    function getTiers()public view returns(Tier[] memory){
        return tiers;
    }

    function togglePause() public onlyOwner{
        paused=!paused;
    }

    //to get the status of the campaign
    function getCampaignStatus() public view returns(CampaignState){
        if(State==CampaignState.Active && block.timestamp>deadline){
            return address(this).balance>=goal?CampaignState.Successful:CampaignState.Failed;
        }
        return State;
    }

    function extendDeadline(uint256 _daysToAdd) public onlyOwner campaignOpen{
      deadline+=_daysToAdd * 1 days;
    }
}