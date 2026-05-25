import { useMemo, useState } from 'react';
import { Download, Bot, Gauge, RotateCcw } from 'lucide-react';
import { format } from 'date-fns';
import { doc, increment, updateDoc, writeBatch } from 'firebase/firestore';
import toast from 'react-hot-toast';
import Layout from '../components/Layout';
import DataTable from '../components/DataTable';
import Modal from '../components/Modal';
import { useCollection } from '../hooks/useFirestore';
import { useExport } from '../hooks/useExport';
import { useAuth } from '../hooks/authContext';
import { getAiUsageSummary, getTodayKey } from '../utils/aiUsage';
import { db } from '../firebase';

const AIUsage = () => {
  const { data: users, loading } = useCollection('users');
  const { exportToExcel } = useExport();
  const { user: currentUser } = useAuth();
  const [searchTerm, setSearchTerm] = useState('');
  const [statusFilter, setStatusFilter] = useState('');
  const [selectedUserId, setSelectedUserId] = useState(null);
  const [isEditingLimit, setIsEditingLimit] = useState(false);
  const [editLimitVal, setEditLimitVal] = useState('');

  const rows = useMemo(() => {
    return users
      .filter((u) => u.role !== 'super_admin')
      .map((u) => {
        const ai = getAiUsageSummary(u);
        return {
          ...u,
          aiToday: ai.todayUsed,
          aiTokensToday: ai.todayTokensUsed,
          aiTotalRequestsUsed: ai.totalRequestsUsed,
          aiTotalTokensUsed: ai.totalTokensUsed,
          aiPromptTokensUsed: ai.promptTokensUsed,
          aiCompletionTokensUsed: ai.completionTokensUsed,
          aiSmartSearchRequests: ai.smartSearchRequests,
          aiOcrRequests: ai.ocrRequests,
          aiLimit: ai.dailyLimit,
          aiRemaining: ai.remaining,
          aiResetCount: ai.resetCount,
          aiLastUsedAt: ai.lastUsedAt,
          aiUtilization: ai.dailyLimit > 0 ? Math.round((ai.todayTokensUsed / ai.dailyLimit) * 100) : 0,
          streakData: u.streak || {},
        };
      });
  }, [users]);

  const handleResetTokens = async (targetUser) => {
    if (currentUser?.role !== 'super_admin') {
      toast.error('Only Super Admin can reset tokens.');
      return;
    }

    const bonus = 50000;
    const targetLabel = targetUser.fullName || targetUser.email || 'this user';

    if (!window.confirm(`Reset tokens for ${targetLabel}? This will add +${bonus} bonus tokens.`)) {
      return;
    }

    try {
      const dayKey = getTodayKey();
      await updateDoc(doc(db, 'users', targetUser.id), {
        [`aiUsage.daily.${dayKey}.bonusRequests`]: increment(bonus),
        'aiUsage.resetCount': increment(1),
        aiResetCount: increment(1),
      });
      toast.success(`Token reset applied (+${bonus})`);
    } catch (error) {
      console.error('Failed to reset tokens:', error);
      toast.error('Failed to reset tokens.');
    }
  };

  const handleSaveLimit = async () => {
    if (!selectedUserId || editLimitVal === '') return;
    const parsed = parseInt(editLimitVal, 10);
    if (isNaN(parsed) || parsed < 1) {
      toast.error('Enter a valid limit greater than 0.');
      return;
    }
    try {
      await updateDoc(doc(db, 'users', selectedUserId), { aiLimit: parsed });
      toast.success(`User AI limit updated to ${parsed}`);
      setIsEditingLimit(false);
    } catch (error) {
      console.error(error);
      toast.error('Failed to update limit.');
    }
  };

  const handleResetStreak = async () => {
    if (!window.confirm("Reset this user's streak to 0?")) return;
    try {
      await updateDoc(doc(db, 'users', selectedUserId), { 'streak.currentStreak': 0 });
      toast.success('Streak reset to 0');
    } catch (e) { toast.error('Failed to reset streak'); }
  };

  const handleGrantBonus = async () => {
    const val = prompt('Enter bonus tokens to grant (e.g. 5000):', '5000');
    if (!val) return;
    const num = parseInt(val, 10);
    if (isNaN(num) || num <= 0) { toast.error('Invalid amount'); return; }
    try {
      await updateDoc(doc(db, 'users', selectedUserId), { 'streak.bonusTokens': increment(num) });
      toast.success(`Granted ${num} bonus tokens`);
    } catch (e) { toast.error('Failed to grant bonus'); }
  };

  const handleOverrideStreak = async () => {
    const val = prompt('Enter new streak days (0-3):', '3');
    if (!val) return;
    const num = parseInt(val, 10);
    if (isNaN(num) || num < 0) { toast.error('Invalid days'); return; }
    try {
      await updateDoc(doc(db, 'users', selectedUserId), { 'streak.currentStreak': num });
      toast.success(`Streak set to ${num} days`);
    } catch (e) { toast.error('Failed to update streak'); }
  };

  const handleBulkSetLimit = async () => {
    if (currentUser?.role !== 'super_admin') {
      toast.error('Only Super Admin can perform bulk updates.');
      return;
    }

    const val = window.prompt("Enter the new AI limit for ALL users (e.g., 10000):", "10000");
    if (!val) return;

    const newLimit = parseInt(val, 10);
    if (isNaN(newLimit) || newLimit < 0) {
      toast.error('Invalid limit amount. Please enter a positive number.');
      return;
    }

    if (!window.confirm(`Are you sure you want to set the AI limit to ${newLimit.toLocaleString()} for ALL users?`)) {
      return;
    }

    const toastId = toast.loading('Updating all users...');
    try {
      const batch = writeBatch(db);
      let count = 0;
      users.forEach(u => {
        if (u.role !== 'super_admin') {
          const ref = doc(db, 'users', u.id);
          batch.update(ref, { aiLimit: newLimit });
          count++;
        }
      });
      await batch.commit();
      toast.success(`Successfully updated limit to ${newLimit.toLocaleString()} for ${count} users.`, { id: toastId });
    } catch (e) {
      console.error(e);
      toast.error('Failed to bulk update limits.', { id: toastId });
    }
  };

  const filteredRows = useMemo(() => {
    return rows.filter((row) => {
      const q = searchTerm.toLowerCase();
      const matchesSearch =
        (row.fullName || '').toLowerCase().includes(q) ||
        (row.email || '').toLowerCase().includes(q) ||
        (row.department || '').toLowerCase().includes(q);

      const matchesStatus =
        statusFilter === ''
          ? true
          : statusFilter === 'at_limit'
            ? row.aiRemaining === 0
            : statusFilter === 'under_50'
              ? row.aiUtilization < 50
              : row.aiUtilization >= 50;

      return matchesSearch && matchesStatus;
    });
  }, [rows, searchTerm, statusFilter]);

  const selectedUser = useMemo(() => {
    if (!selectedUserId) return null;
    return rows.find((row) => row.id === selectedUserId) || null;
  }, [rows, selectedUserId]);

  const summary = useMemo(() => {
    const totalRequests = rows.reduce((acc, r) => acc + r.aiTotalRequestsUsed, 0);
    const totalTokens = rows.reduce((acc, r) => acc + r.aiTotalTokensUsed, 0);
    const totalLimit = rows.reduce((acc, r) => acc + r.aiLimit, 0);
    const atLimit = rows.filter((r) => r.aiRemaining === 0).length;
    return {
      totalRequests,
      totalTokens,
      totalLimit,
      atLimit,
      utilization: totalLimit > 0 ? Math.round((totalTokens / totalLimit) * 100) : 0,
    };
  }, [rows]);

  const handleExport = async () => {
    const exportData = filteredRows.map((u) => ({
      Name: u.fullName || '-',
      Email: u.email || '-',
      Department: u.department || '-',
      Role: u.role || 'user',
      'AI Requests Today': u.aiToday,
      'AI Tokens Today': u.aiTokensToday,
      'AI Total Requests': u.aiTotalRequestsUsed,
      'AI Total Tokens Used': u.aiTotalTokensUsed,
      'AI Prompt Tokens': u.aiPromptTokensUsed,
      'AI Completion Tokens': u.aiCompletionTokensUsed,
      'AI Smart Search Requests': u.aiSmartSearchRequests,
      'AI OCR Requests': u.aiOcrRequests,
      'AI Daily Limit': u.aiLimit,
      'AI Utilization %': u.aiUtilization,
      'AI Reset Count': u.aiResetCount,
      LastLogin:
        u.lastLogin && typeof u.lastLogin.toDate === 'function'
          ? format(u.lastLogin.toDate(), 'dd MMM yyyy, h:mm a')
          : '-',
    }));

    await exportToExcel(exportData, `MediPackages_AI_Usage_${format(new Date(), 'yyyy-MM-dd')}`);
  };

  const columns = [
    { header: '#', width: '40px', render: (_, index) => <span style={{ color: 'var(--text-secondary)', fontSize: '0.85rem' }}>{index + 1}</span> },
    { 
      header: 'User Info', 
      accessor: 'fullName', 
      render: (row) => (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '2px' }}>
          <strong style={{ fontSize: '0.92rem' }}>{row.fullName || '-'}</strong>
          <span style={{ fontSize: '0.78rem', color: 'var(--text-secondary)' }}>{row.email || '-'}</span>
          <span style={{ fontSize: '0.68rem', color: 'var(--primary-blue)', fontWeight: 700, textTransform: 'uppercase', letterSpacing: '0.05em' }}>{row.role || 'user'}</span>
        </div>
      ) 
    },
    { 
      header: 'AI Requests', 
      accessor: 'aiToday', 
      render: (row) => (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '3px' }}>
          <span style={{ fontWeight: 600, fontSize: '0.95rem', color: 'var(--primary-blue)' }}>{row.aiToday} <span style={{ fontSize: '0.70rem', color: 'var(--text-secondary)', fontWeight: 500 }}>TODAY</span></span>
          <span style={{ fontSize: '0.8rem', color: 'var(--text-secondary)', fontWeight: 500 }}>{row.aiTotalRequestsUsed} <span style={{fontSize: '0.70rem'}}>TOTAL</span></span>
        </div>
      ) 
    },
    { 
      header: 'Tokens Used', 
      accessor: 'aiTokensToday', 
      render: (row) => (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '3px' }}>
          <span style={{ fontWeight: 600, fontSize: '0.90rem' }}>{row.aiTokensToday} <span style={{ fontSize: '0.70rem', color: 'var(--text-secondary)', fontWeight: 500 }}>TODAY</span></span>
          <span style={{ fontSize: '0.8rem', color: 'var(--text-secondary)', fontWeight: 500 }}>{row.aiTotalTokensUsed} <span style={{fontSize: '0.70rem'}}>TOTAL</span></span>
        </div>
      ) 
    },
    {
      header: 'Daily Limit',
      accessor: 'aiUtilization',
      render: (row) => {
        const util = row.aiUtilization;
        const color = util >= 90 ? '#ef4444' : util >= 75 ? '#f59e0b' : 'var(--primary-blue)';
        return (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '6px', minWidth: '110px' }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'baseline' }}>
              <span style={{ fontSize: '0.85rem', fontWeight: 700, color: util >= 90 ? '#ef4444' : 'inherit' }}>{util}%</span>
              <span style={{ color: 'var(--text-secondary)', fontSize: '0.72rem', fontWeight: 600 }}>{row.aiRemaining} left</span>
            </div>
            <div style={{ height: '6px', width: '100%', backgroundColor: '#e2e8f0', borderRadius: '4px', overflow: 'hidden' }}>
              <div style={{ 
                height: '100%', 
                width: `${Math.min(100, util)}%`, 
                backgroundColor: color,
                transition: 'width 0.4s ease'
              }} />
            </div>
          </div>
        );
      }
    },
    {
      header: 'Last Used',
      accessor: 'aiLastUsedAt',
      render: (row) => {
        const ts = row.aiLastUsedAt;
        if (!ts) return <span style={{ color: 'var(--text-secondary)' }}>-</span>;
        
        let dateStr = '-';
        if (typeof ts.toDate === 'function') {
          dateStr = format(ts.toDate(), 'dd MMM, hh:mm a');
        } else {
          try {
            dateStr = format(new Date(ts), 'dd MMM, hh:mm a');
          } catch {
            return <span style={{ color: 'var(--text-secondary)' }}>-</span>;
          }
        }
        return <span style={{ fontSize: '0.82rem', color: 'var(--text-secondary)', fontWeight: 500 }}>{dateStr}</span>;
      },
    },
    {
      header: 'Action',
      accessor: 'action',
      render: (row) => (
        <div style={{ display: 'flex', gap: '0.4rem' }}>
          <button
            className="btn btn-secondary btn-sm"
            onClick={() => setSelectedUserId(row.id)}
            title="View AI details"
          >
            Details
          </button>
          {currentUser?.role === 'super_admin' && (
            <button
              className="btn btn-danger btn-sm"
              onClick={() => handleResetTokens(row)}
              title="Reset tokens"
              style={{ backgroundColor: 'transparent', color: '#ef4444', border: '1px solid #fee2e2' }}
            >
              Reset
            </button>
          )}
        </div>
      ),
    },
  ];

  return (
    <Layout>
      <div className="page-header">
        <div>
          <h1>AI Usage</h1>
        </div>
        <div style={{ display: 'flex', gap: '10px' }}>
          {currentUser?.role === 'super_admin' && (
            <button className="btn btn-danger" onClick={handleBulkSetLimit} style={{ backgroundColor: 'var(--primary-blue)' }}>
              Bulk Set Limit
            </button>
          )}
          <button className="btn btn-success" onClick={handleExport}>
            <Download size={16} style={{ marginRight: 8 }} /> Export AI Report
          </button>
        </div>
      </div>

      <div className="stats-grid">
        <div className="card mini-stat">
          <Bot size={20} />
          <div>
            <p>Total AI Requests (All Time)</p>
            <h3>{summary.totalRequests}</h3>
          </div>
        </div>
        <div className="card mini-stat">
          <Gauge size={20} />
          <div>
            <p>Total Tokens Used (All Time)</p>
            <h3>{summary.totalTokens}</h3>
          </div>
        </div>
        <div className="card mini-stat">
          <RotateCcw size={20} />
          <div>
            <p>Users At Limit</p>
            <h3>{summary.atLimit}</h3>
          </div>
        </div>
      </div>

      <div className="toolbar card" style={{ marginBottom: '1rem' }}>
        <div className="search-box">
          <input
            type="text"
            placeholder="Search by name, email, department"
            value={searchTerm}
            onChange={(e) => setSearchTerm(e.target.value)}
          />
        </div>

        <select value={statusFilter} onChange={(e) => setStatusFilter(e.target.value)}>
          <option value="">All Usage States</option>
          <option value="at_limit">At Limit</option>
          <option value="under_50">Under 50%</option>
          <option value="over_50">50% and Above</option>
        </select>
      </div>

      <div className="card">
        <DataTable columns={columns} data={filteredRows} />
        {loading && <div style={{ padding: '1rem' }}>Loading AI usage...</div>}
      </div>

      <Modal
        isOpen={Boolean(selectedUserId)}
        onClose={() => { setSelectedUserId(null); setIsEditingLimit(false); }}
        title="AI Usage Details"
      >
        {selectedUser && (
          <div className="details-wrap">
            <div className="details-identity">
              <h3>{selectedUser.fullName || 'Unknown User'}</h3>
              <p>{selectedUser.email || '-'}</p>
              <div className="identity-tags">
                <span className="tag">{selectedUser.role || 'user'}</span>
                <span className="tag">{selectedUser.department || 'No Department'}</span>
              </div>
            </div>

            <div className="details-grid">
              <div className="metric-card">
                <label>Total Requests</label>
                <strong>{selectedUser.aiTotalRequestsUsed}</strong>
              </div>
              <div className="metric-card">
                <label>Total Tokens</label>
                <strong>{selectedUser.aiTotalTokensUsed}</strong>
              </div>
              <div className="metric-card">
                <label>Requests Today</label>
                <strong>{selectedUser.aiToday}</strong>
              </div>
              <div className="metric-card">
                <label>Tokens Today</label>
                <strong>{selectedUser.aiTokensToday}</strong>
              </div>
              <div className="metric-card" style={currentUser?.role === 'super_admin' ? { gridColumn: '1 / -1', padding: '0.85rem' } : {}}>
                {currentUser?.role === 'super_admin' ? (
                  <>
                    <label style={{ marginBottom: '6px' }}>Daily Limit Override</label>
                    {isEditingLimit ? (
                      <div style={{ display: 'flex', gap: '0.5rem', marginTop: '4px' }}>
                        <input 
                          type="number" 
                          value={editLimitVal} 
                          onChange={e => setEditLimitVal(e.target.value)} 
                          style={{ width: '80px', padding: '0.35rem', borderRadius: '6px', border: '1px solid var(--border-color)' }}
                        />
                        <button onClick={handleSaveLimit} className="btn btn-success btn-sm">Save</button>
                        <button onClick={() => setIsEditingLimit(false)} className="btn btn-secondary btn-sm" style={{ background: 'var(--bg-surface-hover)', color: 'var(--text-secondary)' }}>Cancel</button>
                      </div>
                    ) : (
                      <div style={{ display: 'flex', gap: '0.75rem', alignItems: 'center', marginTop: '2px' }}>
                        <strong style={{ fontSize: '1.1rem' }}>{selectedUser.aiLimit} <span style={{fontSize: '0.75rem', color: 'var(--text-secondary)', fontWeight: 500}}>tokens/day</span></strong>
                        <button onClick={() => { setEditLimitVal(selectedUser.aiLimit); setIsEditingLimit(true); }} className="btn btn-secondary btn-sm" style={{ padding: '0.2rem 0.5rem', background: 'rgba(37, 99, 235, 0.1)', color: 'var(--primary-blue)', border: 'none' }}>Edit</button>
                      </div>
                    )}
                  </>
                ) : (
                  <>
                    <label>Daily Limit</label>
                    <strong>{selectedUser.aiLimit}</strong>
                  </>
                )}
              </div>
              <div className="metric-card">
                <label>Remaining</label>
                <strong>{selectedUser.aiRemaining}</strong>
              </div>
              <div className="metric-card">
                <label>Prompt Tokens</label>
                <strong>{selectedUser.aiPromptTokensUsed}</strong>
              </div>
              <div className="metric-card">
                <label>Completion Tokens</label>
                <strong>{selectedUser.aiCompletionTokensUsed}</strong>
              </div>
              <div className="metric-card">
                <label>Smart Searches</label>
                <strong>{selectedUser.aiSmartSearchRequests}</strong>
              </div>
              <div className="metric-card">
                <label>OCR Requests</label>
                <strong>{selectedUser.aiOcrRequests}</strong>
              </div>
              <div className="metric-card">
                <label>Reset Count</label>
                <strong>{selectedUser.aiResetCount}</strong>
              </div>
              <div className="metric-card wide">
                <label>Last Used</label>
                <strong>
                  {(() => {
                    const ts = selectedUser.aiLastUsedAt;
                    if (!ts) return '-';
                    if (typeof ts.toDate === 'function') return format(ts.toDate(), 'dd MMM yyyy, hh:mm:ss a');
                    try {
                      return format(new Date(ts), 'dd MMM yyyy, hh:mm:ss a');
                    } catch {
                      return '-';
                    }
                  })()}
                </strong>
              </div>
            </div>

            {currentUser?.role === 'super_admin' && (
              <div style={{ marginTop: '1.5rem', background: 'var(--bg-surface-hover)', padding: '1rem', borderRadius: '12px', border: '1px solid var(--border-color)' }}>
                <h4 style={{ margin: '0 0 1rem 0', display: 'flex', alignItems: 'center', gap: '0.5rem', fontSize: '1rem', color: 'var(--text-main)' }}>
                  🔥 Streak & Bonus Management
                </h4>
                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '1rem', marginBottom: '1rem' }}>
                   <div style={{ display: 'flex', flexDirection: 'column' }}>
                     <span style={{ fontSize: '0.75rem', fontWeight: 600, color: 'var(--text-secondary)', textTransform: 'uppercase' }}>Current Streak</span>
                     <strong style={{ fontSize: '1.1rem' }}>{selectedUser.streakData?.currentStreak || 0} days</strong>
                   </div>
                   <div style={{ display: 'flex', flexDirection: 'column' }}>
                     <span style={{ fontSize: '0.75rem', fontWeight: 600, color: 'var(--text-secondary)', textTransform: 'uppercase' }}>Bonus Tokens</span>
                     <strong style={{ fontSize: '1.1rem', color: 'var(--orange)' }}>{selectedUser.streakData?.bonusTokens || 0}</strong>
                   </div>
                   <div style={{ display: 'flex', flexDirection: 'column' }}>
                     <span style={{ fontSize: '0.75rem', fontWeight: 600, color: 'var(--text-secondary)', textTransform: 'uppercase' }}>Claims This Week</span>
                     <strong style={{ fontSize: '1.1rem' }}>{selectedUser.streakData?.claimsThisWeek || 0} / 2</strong>
                   </div>
                   <div style={{ display: 'flex', flexDirection: 'column' }}>
                     <span style={{ fontSize: '0.75rem', fontWeight: 600, color: 'var(--text-secondary)', textTransform: 'uppercase' }}>Last Active</span>
                     <strong style={{ fontSize: '1.1rem' }}>{selectedUser.streakData?.lastActiveDate || '-'}</strong>
                   </div>
                </div>
                <div style={{ display: 'flex', gap: '0.5rem', flexWrap: 'wrap' }}>
                  <button className="btn btn-secondary btn-sm" onClick={handleGrantBonus}>Grant Bonus Tokens</button>
                  <button className="btn btn-secondary btn-sm" onClick={handleOverrideStreak}>Override Streak Days</button>
                  <button className="btn btn-danger btn-sm" onClick={handleResetStreak} style={{ background: 'transparent', color: '#ef4444', border: '1px solid #fee2e2' }}>Reset Streak to 0</button>
                </div>
              </div>
            )}

          </div>
        )}
      </Modal>

      <style>{`
        .page-header {
          display: flex;
          justify-content: space-between;
          align-items: center;
          margin-bottom: 1rem;
          gap: 1rem;
          flex-wrap: wrap;
        }

        .subtitle {
          color: var(--text-secondary);
          margin-top: 0.25rem;
        }

        .stats-grid {
          display: grid;
          grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
          gap: 1rem;
          margin-bottom: 1rem;
        }

        .mini-stat {
          display: flex;
          align-items: center;
          gap: 0.75rem;
        }

        .mini-stat p {
          color: var(--text-secondary);
          font-size: 0.85rem;
          margin: 0;
        }

        .mini-stat h3 {
          margin: 0.15rem 0 0;
        }

        .toolbar {
          display: flex;
          gap: 0.75rem;
          align-items: center;
          flex-wrap: wrap;
        }

        .search-box {
          position: relative;
          flex: 1;
          min-width: 240px;
        }

        .search-box input {
          width: 100%;
          padding: 0.5rem;
          border: 1px solid var(--border-color);
          border-radius: var(--radius-md);
        }

        select {
          padding: 0.5rem;
          border: 1px solid var(--border-color);
          border-radius: var(--radius-md);
          background: var(--bg-surface);
          color: var(--text-main);
        }

        .details-wrap {
          display: flex;
          flex-direction: column;
          gap: 1rem;
        }

        .details-identity {
          background: var(--bg-surface-hover);
          border: 1px solid var(--border-color);
          border-radius: 12px;
          padding: 0.9rem 1rem;
        }

        .details-identity h3 {
          margin: 0;
          font-size: 1.1rem;
        }

        .details-identity p {
          margin: 0.25rem 0 0.5rem;
          color: var(--text-secondary);
          font-size: 0.92rem;
        }

        .identity-tags {
          display: flex;
          gap: 0.45rem;
          flex-wrap: wrap;
        }

        .tag {
          background: rgba(37, 99, 235, 0.1);
          color: var(--primary-blue);
          border-radius: 999px;
          padding: 0.2rem 0.55rem;
          font-size: 0.78rem;
          font-weight: 600;
          text-transform: capitalize;
        }

        .details-grid {
          display: grid;
          grid-template-columns: 1fr 1fr;
          gap: 0.7rem;
        }

        .metric-card {
          border: 1px solid var(--border-color);
          border-radius: 10px;
          padding: 0.65rem 0.75rem;
          background: var(--bg-surface);
          display: flex;
          flex-direction: column;
          gap: 0.3rem;
        }

        .metric-card label {
          font-size: 0.75rem;
          font-weight: 700;
          color: var(--text-secondary);
          text-transform: uppercase;
          letter-spacing: 0.03em;
        }

        .metric-card strong {
          font-size: 1rem;
          color: var(--text-main);
          line-height: 1.25;
          word-break: break-word;
        }

        .metric-card.wide {
          grid-column: span 2;
        }

        @media (max-width: 768px) {
          .details-grid {
            grid-template-columns: 1fr;
          }

          .metric-card.wide {
            grid-column: span 1;
          }
        }
      `}</style>
    </Layout>
  );
};

export default AIUsage;
