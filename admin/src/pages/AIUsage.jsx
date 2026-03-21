import { useMemo, useState } from 'react';
import { Download, Bot, Gauge, RotateCcw } from 'lucide-react';
import { format } from 'date-fns';
import { doc, increment, updateDoc } from 'firebase/firestore';
import toast from 'react-hot-toast';
import Layout from '../components/Layout';
import DataTable from '../components/DataTable';
import Modal from '../components/Modal';
import { useCollection } from '../hooks/useFirestore';
import { useExport } from '../hooks/useExport';
import { useAuth } from '../hooks/authContext';
import { getAiUsageSummary } from '../utils/aiUsage';
import { db } from '../firebase';

const AIUsage = () => {
  const { data: users, loading } = useCollection('users');
  const { exportToExcel } = useExport();
  const { user: currentUser } = useAuth();
  const [searchTerm, setSearchTerm] = useState('');
  const [statusFilter, setStatusFilter] = useState('');
  const [selectedUserId, setSelectedUserId] = useState(null);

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
          aiUtilization: ai.dailyLimit > 0 ? Math.round((ai.todayUsed / ai.dailyLimit) * 100) : 0,
        };
      });
  }, [users]);

  const handleResetTokens = async (targetUser) => {
    if (currentUser?.role !== 'super_admin') {
      toast.error('Only Super Admin can reset tokens.');
      return;
    }

    const bonus = targetUser.role === 'admin' ? 25 : 20;
    const targetLabel = targetUser.fullName || targetUser.email || 'this user';

    if (!window.confirm(`Reset tokens for ${targetLabel}? This will add +${bonus} bonus tokens.`)) {
      return;
    }

    try {
      await updateDoc(doc(db, 'users', targetUser.id), {
        'aiUsage.limitBonusRequests': increment(bonus),
        'aiUsage.resetCount': increment(1),
        aiLimitBonusRequests: increment(bonus),
        aiResetCount: increment(1),
      });
      toast.success(`Token reset applied (+${bonus})`);
    } catch (error) {
      console.error('Failed to reset tokens:', error);
      toast.error('Failed to reset tokens.');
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
      utilization: totalLimit > 0 ? Math.round((totalRequests / totalLimit) * 100) : 0,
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
    { header: '#', width: '50px', render: (_, index) => index + 1 },
    { header: 'Name', accessor: 'fullName', render: (row) => row.fullName || '-' },
    { header: 'Role', accessor: 'role', render: (row) => row.role || 'user' },
    { header: 'Total Requests', accessor: 'aiTotalRequestsUsed' },
    { header: 'Total Tokens Used', accessor: 'aiTotalTokensUsed' },
    {
      header: 'Last Used',
      accessor: 'aiLastUsedAt',
      render: (row) => {
        const ts = row.aiLastUsedAt;
        if (!ts) return '-';
        if (typeof ts.toDate === 'function') return format(ts.toDate(), 'dd MMM, hh:mm:ss a');
        try {
          return format(new Date(ts), 'dd MMM, hh:mm:ss a');
        } catch {
          return '-';
        }
      },
    },
    { header: 'Utilization', accessor: 'aiUtilization', render: (row) => `${row.aiUtilization}%` },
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
              className="btn btn-secondary btn-sm"
              onClick={() => handleResetTokens(row)}
              title="Reset tokens"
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
        <button className="btn btn-success" onClick={handleExport}>
          <Download size={16} style={{ marginRight: 8 }} /> Export AI Report
        </button>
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
        onClose={() => setSelectedUserId(null)}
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
              <div className="metric-card">
                <label>Daily Limit</label>
                <strong>{selectedUser.aiLimit}</strong>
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
          background: white;
        }

        .details-wrap {
          display: flex;
          flex-direction: column;
          gap: 1rem;
        }

        .details-identity {
          background: #f8fafc;
          border: 1px solid #e2e8f0;
          border-radius: 12px;
          padding: 0.9rem 1rem;
        }

        .details-identity h3 {
          margin: 0;
          font-size: 1.1rem;
        }

        .details-identity p {
          margin: 0.25rem 0 0.5rem;
          color: #64748b;
          font-size: 0.92rem;
        }

        .identity-tags {
          display: flex;
          gap: 0.45rem;
          flex-wrap: wrap;
        }

        .tag {
          background: #dbeafe;
          color: #1d4ed8;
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
          border: 1px solid #e2e8f0;
          border-radius: 10px;
          padding: 0.65rem 0.75rem;
          background: #ffffff;
          display: flex;
          flex-direction: column;
          gap: 0.3rem;
        }

        .metric-card label {
          font-size: 0.75rem;
          font-weight: 700;
          color: #64748b;
          text-transform: uppercase;
          letter-spacing: 0.03em;
        }

        .metric-card strong {
          font-size: 1rem;
          color: #0f172a;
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
