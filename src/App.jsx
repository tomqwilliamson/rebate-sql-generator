import { useState } from 'react';
import { Plus, Trash2, Download, Copy, Eye, Settings } from 'lucide-react';

const RebateSQLGenerator = () => {
  const [contracts, setContracts] = useState([]);
  const [activeTab, setActiveTab] = useState('contracts');
  const [generatedSQL, setGeneratedSQL] = useState('');
  const [isGenerating, setIsGenerating] = useState(false);

  // Contract template
  const createNewContract = () => {
    const today = new Date('2025-08-05');
    const nextYear = new Date(today);
    nextYear.setFullYear(today.getFullYear() + 1);
    
    const formatDate = (date) => {
      return date.toISOString().split('T')[0];  // Returns YYYY-MM-DD format
    };

    return {
      id: Date.now(),
      contractNumber: '',
      contractStartDate: formatDate(today),
      contractEndDate: formatDate(nextYear),
      rebateStartDate: formatDate(today),
      rebateEndDate: formatDate(nextYear),
      rebates: [createNewRebate()]
    };
  };

  const createNewRebate = () => ({
    id: Date.now(),
    frequency: 'Quarterly',
    type: 'Unit-Based',
    items: [],
    tiers: [],
    specialCalculations: null
  });

  const createNewTier = () => ({
    id: Date.now(),
    threshold: 0,
    rebateAmount: 0,
    name: ''
  });

  const frequencyOptions = ['Quarterly', 'Semi-Annual', 'Annual'];
  const rebateTypes = ['Unit-Based', 'Commitment', 'Market Share Commitment'];

  const addContract = () => {
    setContracts([...contracts, createNewContract()]);
  };

  const updateContract = (contractId, field, value) => {
    setContracts(contracts.map(contract => 
      contract.id === contractId ? { ...contract, [field]: value } : contract
    ));
  };

  const addRebate = (contractId) => {
    setContracts(contracts.map(contract => 
      contract.id === contractId 
        ? { ...contract, rebates: [...contract.rebates, createNewRebate()] }
        : contract
    ));
  };

  const updateRebate = (contractId, rebateId, field, value) => {
    setContracts(contracts.map(contract => 
      contract.id === contractId 
        ? {
            ...contract,
            rebates: contract.rebates.map(rebate =>
              rebate.id === rebateId ? { ...rebate, [field]: value } : rebate
            )
          }
        : contract
    ));
  };

  const addTier = (contractId, rebateId) => {
    setContracts(contracts.map(contract => 
      contract.id === contractId 
        ? {
            ...contract,
            rebates: contract.rebates.map(rebate =>
              rebate.id === rebateId 
                ? { ...rebate, tiers: [...rebate.tiers, createNewTier()] }
                : rebate
            )
          }
        : contract
    ));
  };

  const updateTier = (contractId, rebateId, tierId, field, value) => {
    setContracts(contracts.map(contract => 
      contract.id === contractId 
        ? {
            ...contract,
            rebates: contract.rebates.map(rebate =>
              rebate.id === rebateId 
                ? {
                    ...rebate,
                    tiers: rebate.tiers.map(tier =>
                      tier.id === tierId ? { ...tier, [field]: value } : tier
                    )
                  }
                : rebate
            )
          }
        : contract
    ));
  };

  const addItem = (contractId, rebateId, itemType) => {
    setContracts(contracts.map(contract => 
      contract.id === contractId 
        ? {
            ...contract,
            rebates: contract.rebates.map(rebate =>
              rebate.id === rebateId 
                ? { 
                    ...rebate, 
                    items: [...rebate.items, { id: Date.now(), type: itemType, value: '' }] 
                  }
                : rebate
            )
          }
        : contract
    ));
  };

  const updateItem = (contractId, rebateId, itemId, value) => {
    setContracts(contracts.map(contract => 
      contract.id === contractId 
        ? {
            ...contract,
            rebates: contract.rebates.map(rebate =>
              rebate.id === rebateId 
                ? {
                    ...rebate,
                    items: rebate.items.map(item =>
                      item.id === itemId ? { ...item, value } : item
                    )
                  }
                : rebate
            )
          }
        : contract
    ));
  };

  const generateSQL = () => {
    let sql = `-------------------------------------------------------------------------------------
-- Generated Rebate Dashboard SQL
-- Generated on: ${new Date().toISOString()}
-------------------------------------------------------------------------------------

`;

    const contractCTEs = [];
    const finalUnions = [];

    contracts.forEach(contract => {
      contract.rebates.forEach((rebate, rebateIndex) => {
        const baseName = `${contract.contractNumber.replace('-', '_')}_${rebateIndex + 1}`;
        
        // Generate aggregation CTE
        const aggregationCTE = generateAggregationCTE(baseName, contract, rebate);
        const tiersCTE = generateTiersCTE(baseName, rebate);
        const expectedRebateCTE = generateExpectedRebateCTE(baseName, contract, rebate);
        
        contractCTEs.push(aggregationCTE, tiersCTE, expectedRebateCTE);
        finalUnions.push(`SELECT * FROM ${baseName}_expected_rebate`);
      });
    });

    sql += contractCTEs.join('\n\n') + '\n\n';
    sql += 'COMBINED as (\n\n' + finalUnions.join('\n\nUNION\n\n') + '\n\n)\n\n';
    sql += 'SELECT * FROM COMBINED';

    setGeneratedSQL(sql);
  };

  const generateAggregationCTE = (baseName, contract, rebate) => {
    const periodExpression = rebate.frequency === 'Quarterly' 
      ? "CAST(DATE_TRUNC('QUARTER', AUTHORIZED_DATE_AND_TIME) as date)"
      : rebate.frequency === 'Semi-Annual'
      ? `CASE
        WHEN MONTH(AUTHORIZED_DATE_AND_TIME) BETWEEN 1 AND 6 THEN 
            TO_DATE(YEAR(AUTHORIZED_DATE_AND_TIME) || '-01-01')
        ELSE 
            TO_DATE(YEAR(AUTHORIZED_DATE_AND_TIME) || '-07-01')
    END`
      : "TO_DATE(YEAR(AUTHORIZED_DATE_AND_TIME) || '-01-01')";

    const premierItems = rebate.items.filter(item => item.type === 'premier').map(item => `'${item.value}'`).join(',\n            ');
    const erpItems = rebate.items.filter(item => item.type === 'erp').map(item => `'${item.value}'`).join(',\n            ');

    let whereClause = '';
    if (premierItems && erpItems) {
      whereClause = `AND (PREMIER_MANUFACTURER_ITEM_NUMBER in (
            ${premierItems})
            OR ERP_ITEM_NUMBER in (
            ${erpItems}))`;
    } else if (premierItems) {
      whereClause = `AND PREMIER_MANUFACTURER_ITEM_NUMBER in (
            ${premierItems})`;
    } else if (erpItems) {
      whereClause = `AND ERP_ITEM_NUMBER in (
            ${erpItems})`;
    }

    return `${baseName}_aggregated_data AS (
    SELECT
        ${periodExpression} AS MEASURE_PERIOD,
        SUM(ORDERED_QUANTITY) AS TOTAL_ORDERED
    FROM
        BRONZE.PREMIER.PO_HISTORY_ITEMS
    WHERE RECEIVING_STATUS_DESCRIPTION = 'Fully Received'
        AND INVOICE_MATCH_STATUS_DESCRIPTION = 'Matched'
        AND AUTHORIZED_DATE_AND_TIME >= '${contract.rebateStartDate}' 
        AND AUTHORIZED_DATE_AND_TIME <= '${contract.rebateEndDate}' 
        ${whereClause}
    GROUP BY
        MEASURE_PERIOD
),`;
  };

  const generateTiersCTE = (baseName, rebate) => {
    const sortedTiers = [...rebate.tiers].sort((a, b) => b.threshold - a.threshold);
    
    let tierLogic = '';
    let rebateLogic = '';
    
    sortedTiers.forEach((tier, index) => {
      const condition = `TOTAL_ORDERED >= ${tier.threshold}`;
      tierLogic += `${index === 0 ? '' : '            '}WHEN ${condition} THEN '${tier.name}'\n`;
      rebateLogic += `${index === 0 ? '' : '            '}WHEN ${condition} THEN ${tier.rebateAmount} * TOTAL_ORDERED\n`;
    });

    return `${baseName}_rebate_tiers AS (
    SELECT
        MEASURE_PERIOD,
        TOTAL_ORDERED,
        CASE
            ${tierLogic}            ELSE 'No Tier'
        END AS REBATE_TIER,
        CASE
            ${rebateLogic}            ELSE 0
        END AS rebate_amount
    FROM
        ${baseName}_aggregated_data
),`;
  };

  const generateExpectedRebateCTE = (baseName, contract, rebate) => {
    return `${baseName}_expected_rebate as (
SELECT
    '${contract.contractNumber}' as CONTRACT_NUMBER,
    '${rebate.frequency}' as REBATE_FREQUENCY,
    '${rebate.type}' as REBATE_PRIMARY_TYPE,
    '${contract.contractStartDate}' as CONTRACT_START_DATE,
    '${contract.contractEndDate}' as CONTRACT_END_DATE,
    '${contract.rebateStartDate}' as REBATE_START_DATE,
    '${contract.rebateEndDate}' as REBATE_END_DATE,
    CASE 
        WHEN CURRENT_DATE > CONTRACT_END_DATE THEN 'No'
        WHEN CURRENT_DATE < CONTRACT_START_DATE THEN 'No'
        ELSE 'Yes'
    END as CONTRACT_ACTIVE_STATUS,
    CASE 
        WHEN CURRENT_DATE > REBATE_END_DATE THEN 'No'
        WHEN CURRENT_DATE < REBATE_START_DATE THEN 'No'
        ELSE 'Yes'
    END as REBATE_ACTIVE_STATUS,
    MEASURE_PERIOD,
    REBATE_TIER,
    TOTAL_ORDERED,
    REBATE_AMOUNT
FROM
    ${baseName}_rebate_tiers
),`;
  };

  const deleteContract = (contractId) => {
    setContracts(contracts.filter(contract => contract.id !== contractId));
  };

  const deleteRebate = (contractId, rebateId) => {
    setContracts(contracts.map(contract => 
      contract.id === contractId 
        ? { ...contract, rebates: contract.rebates.filter(rebate => rebate.id !== rebateId) }
        : contract
    ));
  };

  const deleteTier = (contractId, rebateId, tierId) => {
    setContracts(contracts.map(contract => 
      contract.id === contractId 
        ? {
            ...contract,
            rebates: contract.rebates.map(rebate =>
              rebate.id === rebateId 
                ? { ...rebate, tiers: rebate.tiers.filter(tier => tier.id !== tierId) }
                : rebate
            )
          }
        : contract
    ));
  };

  const deleteItem = (contractId, rebateId, itemId) => {
    setContracts(contracts.map(contract => 
      contract.id === contractId 
        ? {
            ...contract,
            rebates: contract.rebates.map(rebate =>
              rebate.id === rebateId 
                ? { ...rebate, items: rebate.items.filter(item => item.id !== itemId) }
                : rebate
            )
          }
        : contract
    ));
  };

  const copyToClipboard = () => {
    navigator.clipboard.writeText(generatedSQL);
  };

  return (
    <div className="min-h-screen w-full bg-gradient-to-br from-gray-50 to-gray-100">
      <div className="container mx-auto p-4 md:p-6 min-h-screen">
        <div className="bg-white rounded-xl shadow-xl h-full overflow-hidden border border-gray-100">
          <div className="border-b border-gray-100 bg-white sticky top-0 z-10">
            <div className="max-w-7xl mx-auto">
              <nav className="flex space-x-1 p-1">
                <button
                  onClick={() => setActiveTab('contracts')}
                  className={`flex items-center py-3 px-6 rounded-lg transition-all duration-200 font-medium text-sm ${
                    activeTab === 'contracts'
                      ? 'bg-blue-50 text-blue-700'
                      : 'bg-blue-50/30 text-blue-600 hover:bg-blue-50 hover:text-blue-700'
                  }`}
                >
                  <Settings className="w-4 h-4 mr-2" />
                  Configure Contracts
                </button>
                <button
                  onClick={() => setActiveTab('preview')}
                  className={`flex items-center py-3 px-6 rounded-lg transition-all duration-200 font-medium text-sm ${
                    activeTab === 'preview'
                      ? 'bg-blue-50 text-blue-700'
                      : 'bg-blue-50/30 text-blue-600 hover:bg-blue-50 hover:text-blue-700'
                  }`}
                >
                  <Eye className="w-4 h-4 mr-2" />
                  Preview SQL
                </button>
              </nav>
            </div>
          </div>

          <div className="p-6">
            {activeTab === 'contracts' && (
              <div className="space-y-8">
                <div className="flex justify-between items-center border-b border-gray-100 pb-6">
                  <div>
                    <h1 className="text-3xl font-bold text-gray-900 mb-1">Rebate Contract Configuration</h1>
                    <p className="text-gray-500 text-sm">Configure your rebate contracts and generate SQL queries</p>
                  </div>
                  <button
                    onClick={addContract}
                    className="bg-blue-600 text-white px-5 py-2.5 rounded-lg hover:bg-blue-700 flex items-center transform transition-transform duration-200 hover:scale-105 active:scale-95 shadow-sm"
                  >
                    <Plus className="w-4 h-4 mr-2" />
                    Add Contract
                  </button>
                </div>

                {contracts.map(contract => (
                  <div key={contract.id} className="border border-gray-200 rounded-xl p-6 bg-white shadow-sm hover:shadow-md transition-shadow duration-200">
                    <div className="flex justify-between items-start mb-6">
                      <div>
                        <h2 className="text-xl font-semibold text-gray-800 mb-1">Contract Configuration</h2>
                        <p className="text-sm text-gray-500">Contract ID: {contract.id}</p>
                      </div>
                      <button
                        onClick={() => deleteContract(contract.id)}
                        className="text-blue-500 hover:text-red-600 p-2 rounded-lg hover:bg-blue-50 transition-colors duration-200 bg-transparent"
                      >
                        <Trash2 className="w-4 h-4" />
                      </button>
                    </div>

                    <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4 mb-6">
                      <div>
                        <label className="block text-sm font-medium text-gray-700 mb-1">Contract Number</label>
                        <input
                          type="text"
                          value={contract.contractNumber}
                          onChange={(e) => updateContract(contract.id, 'contractNumber', e.target.value)}
                          className="w-full border border-gray-300 rounded-lg px-4 py-2.5 text-gray-700 bg-white focus:border-blue-500 focus:ring-2 focus:ring-blue-200 outline-none transition-all duration-200"
                          placeholder="BH-CA-013"
                        />
                      </div>
                      <div>
                        <label className="block text-sm font-medium text-gray-700 mb-1">Contract Start Date</label>
                        <input
                          type="date"
                          value={contract.contractStartDate}
                          onChange={(e) => updateContract(contract.id, 'contractStartDate', e.target.value)}
                          className="w-full border border-gray-300 rounded-lg px-4 py-2.5 text-gray-700 bg-white focus:border-blue-500 focus:ring-2 focus:ring-blue-200 outline-none transition-all duration-200"
                          style={{
                            backgroundImage: `url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' fill='none' viewBox='0 0 24 24' stroke='%23374151'%3E%3Cpath stroke-linecap='round' stroke-linejoin='round' stroke-width='2' d='M8 9l4-4 4 4m0 6l-4 4-4-4'/%3E%3C/svg%3E")`,
                            backgroundPosition: 'right 0.5rem center',
                            backgroundSize: '1.5em 1.5em',
                            backgroundRepeat: 'no-repeat',
                            paddingRight: '2.5rem'
                          }}
                          min="2025-01-01" max="2027-12-31"
                        />
                      </div>
                      <div>
                        <label className="block text-sm font-medium text-gray-700 mb-1">Contract End Date</label>
                        <input
                          type="date"
                          value={contract.contractEndDate}
                          onChange={(e) => updateContract(contract.id, 'contractEndDate', e.target.value)}
                          className="w-full border border-gray-300 rounded-lg px-4 py-2.5 text-gray-700 bg-white focus:border-blue-500 focus:ring-2 focus:ring-blue-200 outline-none transition-all duration-200"
                          style={{
                            backgroundImage: `url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' fill='none' viewBox='0 0 24 24' stroke='%23374151'%3E%3Cpath stroke-linecap='round' stroke-linejoin='round' stroke-width='2' d='M8 9l4-4 4 4m0 6l-4 4-4-4'/%3E%3C/svg%3E")`,
                            backgroundPosition: 'right 0.5rem center',
                            backgroundSize: '1.5em 1.5em',
                            backgroundRepeat: 'no-repeat',
                            paddingRight: '2.5rem'
                          }}
                          min="2025-01-01" max="2027-12-31"
                        />
                      </div>
                      <div>
                        <label className="block text-sm font-medium text-gray-700 mb-1">Rebate Start Date</label>
                        <input
                          type="date"
                          value={contract.rebateStartDate}
                          onChange={(e) => updateContract(contract.id, 'rebateStartDate', e.target.value)}
                          className="w-full border border-gray-300 rounded-lg px-4 py-2.5 text-gray-700 bg-white focus:border-blue-500 focus:ring-2 focus:ring-blue-200 outline-none transition-all duration-200"
                          style={{
                            backgroundImage: `url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' fill='none' viewBox='0 0 24 24' stroke='%23374151'%3E%3Cpath stroke-linecap='round' stroke-linejoin='round' stroke-width='2' d='M8 9l4-4 4 4m0 6l-4 4-4-4'/%3E%3C/svg%3E")`,
                            backgroundPosition: 'right 0.5rem center',
                            backgroundSize: '1.5em 1.5em',
                            backgroundRepeat: 'no-repeat',
                            paddingRight: '2.5rem'
                          }}
                          min="2025-01-01" max="2027-12-31"
                        />
                      </div>
                      <div>
                        <label className="block text-sm font-medium text-gray-700 mb-1">Rebate End Date</label>
                        <input
                          type="date"
                          value={contract.rebateEndDate}
                          onChange={(e) => updateContract(contract.id, 'rebateEndDate', e.target.value)}
                          className="w-full border border-gray-300 rounded-lg px-4 py-2.5 text-gray-700 bg-white focus:border-blue-500 focus:ring-2 focus:ring-blue-200 outline-none transition-all duration-200"
                          style={{
                            backgroundImage: `url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' fill='none' viewBox='0 0 24 24' stroke='%23374151'%3E%3Cpath stroke-linecap='round' stroke-linejoin='round' stroke-width='2' d='M8 9l4-4 4 4m0 6l-4 4-4-4'/%3E%3C/svg%3E")`,
                            backgroundPosition: 'right 0.5rem center',
                            backgroundSize: '1.5em 1.5em',
                            backgroundRepeat: 'no-repeat',
                            paddingRight: '2.5rem'
                          }}
                          min="2025-01-01" max="2027-12-31"
                        />
                      </div>
                    </div>

                    <div className="space-y-4">
                      <div className="flex justify-between items-center">
                        <h3 className="text-md font-medium text-gray-700">Rebates</h3>
                        <button
                          onClick={() => addRebate(contract.id)}
                          className="bg-green-600 text-white px-3 py-1 rounded hover:bg-green-700 flex items-center text-sm"
                        >
                          <Plus className="w-3 h-3 mr-1" />
                          Add Rebate
                        </button>
                      </div>

                      {contract.rebates.map(rebate => (
                        <div key={rebate.id} className="border border-gray-200 rounded-xl p-5 bg-white shadow-sm hover:shadow-md transition-all duration-200 space-y-4">
                          <div className="flex justify-between items-start">
                            <div>
                              <h4 className="font-semibold text-gray-700 mb-1">Rebate Configuration</h4>
                              <p className="text-sm text-gray-500">Configure rebate details and tiers</p>
                            </div>
                            <button
                              onClick={() => deleteRebate(contract.id, rebate.id)}
                              className="text-blue-500 hover:text-red-600 p-2 rounded-lg hover:bg-blue-50 transition-colors duration-200 bg-transparent"
                            >
                              <Trash2 className="w-3.5 h-3.5" />
                            </button>
                          </div>

                          <div className="grid grid-cols-1 md:grid-cols-2 gap-4 mb-4">
                            <div>
                              <label className="block text-sm font-medium text-gray-700 mb-1">Frequency</label>
                              <select
                                value={rebate.frequency}
                                onChange={(e) => updateRebate(contract.id, rebate.id, 'frequency', e.target.value)}
                                className="w-full border border-gray-300 rounded-lg px-4 py-2.5 text-gray-700 bg-white focus:border-blue-500 focus:ring-2 focus:ring-blue-200 outline-none appearance-none cursor-pointer"
                                style={{
                                  backgroundImage: `url("data:image/svg+xml,%3csvg xmlns='http://www.w3.org/2000/svg' fill='none' viewBox='0 0 20 20'%3e%3cpath stroke='%236b7280' stroke-linecap='round' stroke-linejoin='round' stroke-width='1.5' d='M6 8l4 4 4-4'/%3e%3c/svg%3e")`,
                                  backgroundPosition: `right 0.5rem center`,
                                  backgroundRepeat: `no-repeat`,
                                  backgroundSize: `1.5em 1.5em`,
                                  paddingRight: `2.5rem`
                                }}
                              >
                                {frequencyOptions.map(option => (
                                  <option key={option} value={option}>{option}</option>
                                ))}
                              </select>
                            </div>
                            <div>
                              <label className="block text-sm font-medium text-gray-700 mb-1">Type</label>
                              <select
                                value={rebate.type}
                                onChange={(e) => updateRebate(contract.id, rebate.id, 'type', e.target.value)}
                                className="w-full border border-gray-300 rounded-lg px-4 py-2.5 text-gray-700 bg-white focus:border-blue-500 focus:ring-2 focus:ring-blue-200 outline-none appearance-none cursor-pointer"
                              >
                                {rebateTypes.map(option => (
                                  <option key={option} value={option}>{option}</option>
                                ))}
                              </select>
                            </div>
                          </div>

                          {/* Items Section */}
                          <div className="mb-6 bg-gray-50 rounded-lg p-4">
                            <div className="flex justify-between items-center mb-4">
                              <h5 className="text-sm font-semibold text-gray-700">Product Items</h5>
                              <div className="flex space-x-2">
                                <button
                                  onClick={() => addItem(contract.id, rebate.id, 'premier')}
                                  className="inline-flex items-center justify-center w-36 text-sm font-medium px-4 py-2 rounded-lg bg-blue-600 text-white hover:bg-blue-700 transform transition-all duration-200 hover:scale-105 active:scale-95 shadow-sm"
                                >
                                  <Plus className="w-4 h-4 mr-1.5" />
                                  Add Premier
                                </button>
                                <button
                                  onClick={() => addItem(contract.id, rebate.id, 'erp')}
                                  className="inline-flex items-center justify-center w-36 text-sm font-medium px-4 py-2 rounded-lg bg-purple-600 text-white hover:bg-purple-700 transform transition-all duration-200 hover:scale-105 active:scale-95 shadow-sm"
                                >
                                  <Plus className="w-4 h-4 mr-1.5" />
                                  Add ERP
                                </button>
                              </div>
                            </div>
                            <div className="space-y-2">
                              {rebate.items.map(item => (
                                <div key={item.id} className="flex items-center gap-3 bg-white p-2 rounded-lg shadow-sm">
                                  <span className={`px-3 py-1 rounded-md text-xs font-medium w-20 text-center ${
                                    item.type === 'premier' ? 'bg-blue-100 text-blue-800' : 'bg-purple-100 text-purple-800'
                                  }`}>
                                    {item.type === 'premier' ? 'Premier' : 'ERP'}
                                  </span>
                                  <input
                                    type="text"
                                    value={item.value}
                                    onChange={(e) => updateItem(contract.id, rebate.id, item.id, e.target.value)}
                                    className="flex-1 border border-gray-300 rounded-lg px-3 py-2 text-sm text-gray-700 bg-white focus:border-blue-500 focus:ring-2 focus:ring-blue-200 outline-none"
                                    placeholder={item.type === 'premier' ? 'WMFLXPERPROC' : '800005719'}
                                  />
                                  <button
                                    onClick={() => deleteItem(contract.id, rebate.id, item.id)}
                                    className="text-blue-400 hover:text-red-500 p-1.5 hover:bg-blue-50 rounded-md transition-colors bg-transparent"
                                  >
                                    <Trash2 className="w-4 h-4" />
                                  </button>
                                </div>
                              ))}
                            </div>
                          </div>

                          {/* Tiers Section */}
                          <div className="bg-gray-50 rounded-lg p-4">
                            <div className="flex justify-between items-center mb-4">
                              <h5 className="text-sm font-semibold text-gray-700">Rebate Tiers</h5>
                              <button
                                onClick={() => addTier(contract.id, rebate.id)}
                                className="inline-flex items-center justify-center text-sm font-medium px-4 py-2 rounded-lg bg-orange-600 text-white hover:bg-orange-700 transform transition-all duration-200 hover:scale-105 active:scale-95 shadow-sm"
                              >
                                <Plus className="w-4 h-4 mr-1.5" />
                                Add Tier
                              </button>
                            </div>
                            <div className="space-y-2">
                              {rebate.tiers.length === 0 && (
                                <div className="text-center py-4 text-gray-500 text-sm bg-white rounded-lg">
                                  No tiers added yet. Click "Add Tier" to create one.
                                </div>
                              )}
                              {rebate.tiers.map(tier => (
                                <div key={tier.id} className="grid grid-cols-4 gap-3 bg-white p-3 rounded-lg shadow-sm items-center">
                                  <input
                                    type="text"
                                    value={tier.name}
                                    onChange={(e) => updateTier(contract.id, rebate.id, tier.id, 'name', e.target.value)}
                                    className="border border-gray-300 rounded-lg px-3 py-2 text-sm text-gray-700 bg-white focus:border-blue-500 focus:ring-2 focus:ring-blue-200 outline-none"
                                    placeholder="Tier 1"
                                  />
                                  <input
                                    type="number"
                                    value={tier.threshold}
                                    onChange={(e) => updateTier(contract.id, rebate.id, tier.id, 'threshold', parseInt(e.target.value) || 0)}
                                    className="border border-gray-300 rounded-lg px-3 py-2 text-sm text-gray-700 bg-white focus:border-blue-500 focus:ring-2 focus:ring-blue-200 outline-none"
                                    placeholder="Threshold"
                                  />
                                  <input
                                    type="number"
                                    value={tier.rebateAmount}
                                    onChange={(e) => updateTier(contract.id, rebate.id, tier.id, 'rebateAmount', parseInt(e.target.value) || 0)}
                                    className="border border-gray-300 rounded-lg px-3 py-2 text-sm text-gray-700 bg-white focus:border-blue-500 focus:ring-2 focus:ring-blue-200 outline-none"
                                    placeholder="Rebate Amount"
                                  />
                                  <button
                                    onClick={() => deleteTier(contract.id, rebate.id, tier.id)}
                                    className="text-blue-600 hover:text-red-800 p-1 hover:bg-blue-50 rounded-md transition-colors justify-self-center bg-transparent"
                                  >
                                    <Trash2 className="w-4 h-4" />
                                  </button>
                                </div>
                              ))}
                            </div>
                          </div>
                        </div>
                      ))}
                    </div>
                  </div>
                ))}

                <div className="flex justify-center">
                  <button
                    onClick={() => {
                      setIsGenerating(true);
                      generateSQL();
                      setTimeout(() => setIsGenerating(false), 1000);
                    }}
                    className={`bg-gradient-to-r from-green-600 to-green-700 text-white px-8 py-3.5 rounded-xl hover:from-green-700 hover:to-green-800 flex items-center transform transition-all duration-200 hover:scale-105 active:scale-95 shadow-lg ${isGenerating ? 'opacity-75 cursor-wait' : ''}`}
                    disabled={isGenerating}
                  >
                    {isGenerating ? (
                      <>
                        <div className="w-5 h-5 border-2 border-white border-t-transparent rounded-full animate-spin mr-3"></div>
                        Generating...
                      </>
                    ) : (
                      <>
                        <Download className="w-5 h-5 mr-2" />
                        Generate SQL
                      </>
                    )}
                  </button>
                </div>
              </div>
            )}

            {activeTab === 'preview' && (
              <div className="space-y-4">
                <div className="flex justify-between items-center">
                  <h2 className="text-xl font-bold text-gray-900">Generated SQL Preview</h2>
                  <button
                    onClick={copyToClipboard}
                    className="bg-blue-600 text-white px-4 py-2 rounded-lg hover:bg-blue-700 flex items-center"
                  >
                    <Copy className="w-4 h-4 mr-2" />
                    Copy to Clipboard
                  </button>
                </div>
                <div className="bg-gray-50 border border-gray-200 text-gray-800 p-4 rounded-lg overflow-auto max-h-96">
                  <pre className="text-sm font-mono">{generatedSQL || 'Click "Generate SQL" to see the output...'}</pre>
                </div>
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
};

export default RebateSQLGenerator;