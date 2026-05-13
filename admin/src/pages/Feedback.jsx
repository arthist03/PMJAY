import { useState, useMemo } from 'react';
import { Search, Download, Star, Filter, Calendar } from 'lucide-react';
import { format, isWithinInterval, startOfDay, endOfDay, parseISO } from 'date-fns';
import Layout from '../components/Layout';
import DataTable from '../components/DataTable';
import Modal from '../components/Modal';
import StarRating from '../components/StarRating';
import { useCollection } from '../hooks/useFirestore';
import { useExport } from '../hooks/useExport';
import '../styles/global.css';

const Feedback = () => {
    const { data: feedback, loading } = useCollection('feedback');
    const { exportToExcel } = useExport();

    const [searchTerm, setSearchTerm] = useState('');
    const [deptFilter, setDeptFilter] = useState('');
    const [ratingFilter, setRatingFilter] = useState('');
    const [startDate, setStartDate] = useState('');
    const [endDate, setEndDate] = useState('');

    const [selectedFeedback, setSelectedFeedback] = useState(null);
    const [isModalOpen, setIsModalOpen] = useState(false);

    // Stats
    const stats = useMemo(() => {
        if (!feedback || feedback.length === 0) return { total: 0, avg: 0, common: '-' };
        const total = feedback.length;
        const sum = feedback.reduce((acc, curr) => acc + (Number(curr.rating) || 0), 0);
        const avg = (sum / total).toFixed(1);

        const counts = {};
        feedback.forEach(f => {
            const r = Math.round(Number(f.rating) || 0);
            counts[r] = (counts[r] || 0) + 1;
        });
        const common = Object.entries(counts).sort((a, b) => b[1] - a[1])[0]?.[0] || '-';

        return { total, avg, common: Number(common) };
    }, [feedback]);

    // Unique Departments
    const departments = useMemo(() => {
        if (!feedback) return [];
        return [...new Set(feedback.map(f => f.department).filter(Boolean))];
    }, [feedback]);

    const filteredFeedback = useMemo(() => {
        if (!feedback) return [];
        return feedback.filter(item => {
            const matchesSearch = (
                (item.department || '').toLowerCase().includes(searchTerm.toLowerCase()) ||
                (item.improvement || '').toLowerCase().includes(searchTerm.toLowerCase()) ||
                (item.additionalFeedback || '').toLowerCase().includes(searchTerm.toLowerCase())
            );
            const matchesDept = deptFilter ? item.department === deptFilter : true;
            const matchesRating = ratingFilter ? Math.round(Number(item.rating)) === Number(ratingFilter) : true;

            let matchesDate = true;
            if (startDate && endDate) {
                if (item.createdAt && typeof item.createdAt.toDate === 'function') {
                    const date = item.createdAt.toDate();
                    matchesDate = isWithinInterval(date, {
                        start: startOfDay(parseISO(startDate)),
                        end: endOfDay(parseISO(endDate))
                    });
                } else {
                    matchesDate = false;
                }
            }

            return matchesSearch && matchesDept && matchesRating && matchesDate;
        });
    }, [feedback, searchTerm, deptFilter, ratingFilter, startDate, endDate]);

    const handleExport = async () => {
        const exportData = filteredFeedback.map(item => {
            let dateStr = '-';
            const ts = item.timestamp || item.createdAt;
            if (ts) {
                if (typeof ts.toDate === 'function') {
                    dateStr = format(ts.toDate(), "dd MMM yyyy, h:mm a");
                } else {
                    try {
                        dateStr = format(new Date(ts), "dd MMM yyyy, h:mm a");
                    } catch (e) {
                        // ignore
                    }
                }
            }
            return {
                Date: dateStr,
                Department: item.department || '-',
                Position: item.position || '-',
                'Ease of Use': item.easeOfUseRating ? Number(item.easeOfUseRating).toFixed(1) : '-',
                'Data Accuracy': item.dataAccuracyRating ? Number(item.dataAccuracyRating).toFixed(1) : '-',
                'App Speed': item.appSpeedRating ? Number(item.appSpeedRating).toFixed(1) : '-',
                'Overall Rating': item.rating ? Number(item.rating).toFixed(1) : '-',
                'Improvement Suggested': item.improvementText || item.improvement || '-',
                'Additional Feedback': item.additionalFeedback || '-',
            };
        });
        await exportToExcel(exportData, `MediPackages_Feedback_${format(new Date(), 'yyyy-MM-dd')}`);
    };

    const columns = [
        { header: '#', width: '50px', render: (_, index) => index + 1 },
        {
            header: 'Date', accessor: 'timestamp', render: (row) => {
                const ts = row.timestamp || row.createdAt;
                if (ts && typeof ts.toDate === 'function') return format(ts.toDate(), "dd MMM, h:mm a");
                if (ts) {
                    try { return format(new Date(ts), "dd MMM, h:mm a"); } catch (e) { return '-'; }
                }
                return '-';
            }
        },
        { header: 'Department', accessor: 'department', render: (row) => row.department || '-' },
        { header: 'Position', accessor: 'position', render: (row) => row.position || '-' },
        { header: 'Ease of Use', accessor: 'easeOfUseRating', render: (row) => row.easeOfUseRating ? <StarRating rating={row.easeOfUseRating} /> : '-' },
        { header: 'Data Accuracy', accessor: 'dataAccuracyRating', render: (row) => row.dataAccuracyRating ? <StarRating rating={row.dataAccuracyRating} /> : '-' },
        { header: 'App Speed', accessor: 'appSpeedRating', render: (row) => row.appSpeedRating ? <StarRating rating={row.appSpeedRating} /> : '-' },
        {
            header: 'What to Improve', accessor: 'improvementText', render: (row) => (
                <span title={row.improvementText || row.improvement}>
                    {(row.improvementText || row.improvement) && (row.improvementText || row.improvement).length > 25
                        ? (row.improvementText || row.improvement).substring(0, 25) + '...'
                        : (row.improvementText || row.improvement) || '-'}
                </span>
            )
        },
        {
            header: 'Action', width: '80px', render: (row) => (
                <button className="btn btn-secondary btn-sm" onClick={() => { setSelectedFeedback(row); setIsModalOpen(true); }}>
                    View
                </button>
            )
        }
    ];

    return (
        <>
            <Layout>
                <div className="page-header">
                    <div className="header-title">
                        <h1>Feedback Center</h1>
                        <p className="subtitle">Insights from your users</p>
                    </div>
                    <button className="btn btn-export" onClick={handleExport}>
                        <Download size={18} />
                        <span>Export Report</span>
                    </button>
                </div>

                <div className="feedback-stats">
                    <div className="stat-card blue-gradient">
                        <div className="stat-icon-wrapper">
                            <span className="stat-icon">💬</span>
                        </div>
                        <div className="stat-content">
                            <div className="stat-value">{stats.total}</div>
                            <div className="stat-label">Total Responses</div>
                        </div>
                    </div>
                    <div className="stat-card orange-gradient">
                        <div className="stat-icon-wrapper">
                            <span className="stat-icon">⭐</span>
                        </div>
                        <div className="stat-content">
                            <div className="stat-value flex-center">
                                {stats.avg}
                            </div>
                            <div className="stat-label">Average Rating</div>
                        </div>
                    </div>
                    <div className="stat-card green-gradient">
                        <div className="stat-icon-wrapper">
                            <span className="stat-icon">🏆</span>
                        </div>
                        <div className="stat-content">
                            <div className="stat-value">{stats.common} Stars</div>
                            <div className="stat-label">Most Common</div>
                        </div>
                    </div>
                </div>

                <div className="toolbar-container">
                    <div className="search-box-modern">
                        <Search size={20} className="search-icon" />
                        <input
                            type="text"
                            placeholder="Search by department, feedback..."
                            value={searchTerm}
                            onChange={(e) => setSearchTerm(e.target.value)}
                        />
                    </div>

                    <div className="filters-modern">
                        <div className="filter-group">
                            <Filter size={16} className="filter-icon" />
                            <select value={deptFilter} onChange={(e) => setDeptFilter(e.target.value)}>
                                <option value="">All Departments</option>
                                {departments.map(d => <option key={d} value={d}>{d}</option>)}
                            </select>
                        </div>

                        <div className="filter-group">
                            <Star size={16} className="filter-icon" />
                            <select value={ratingFilter} onChange={(e) => setRatingFilter(e.target.value)}>
                                <option value="">All Ratings</option>
                                {[5, 4, 3, 2, 1].map(r => <option key={r} value={r}>{r} Stars</option>)}
                            </select>
                        </div>

                        <div className="date-filter-modern">
                            <Calendar size={16} className="filter-icon" />
                            <input type="date" value={startDate} onChange={(e) => setStartDate(e.target.value)} />
                            <span className="date-separator">to</span>
                            <input type="date" value={endDate} onChange={(e) => setEndDate(e.target.value)} />
                        </div>
                    </div>
                </div>

                <div className="table-card">
                    <DataTable columns={columns} data={filteredFeedback} />
                    {loading && <div className="loading-state"><div className="spinner"></div> Loading feedback...</div>}
                </div>

                <Modal isOpen={isModalOpen} onClose={() => setIsModalOpen(false)} title="Feedback Details">
                    {selectedFeedback && (
                        <div className="feedback-detail">
                            <div className="rating-hero">
                                <div className="hero-stars">
                                    <StarRating rating={selectedFeedback.rating} />
                                </div>
                                <div className="hero-score">{selectedFeedback.rating}.0</div>
                            </div>

                            <div className="detail-grid">
                                <div className="detail-item">
                                    <label>Department</label>
                                    <p className="detail-value">{selectedFeedback.department || '-'}</p>
                                </div>
                                <div className="detail-item">
                                    <label>Position</label>
                                    <p className="detail-value">{selectedFeedback.position || '-'}</p>
                                </div>
                                <div className="detail-item full-width">
                                    <label>Date Submitted</label>
                                    <p className="detail-value">
                                        {(() => {
                                            const ts = selectedFeedback.timestamp || selectedFeedback.createdAt;
                                            if (ts && typeof ts.toDate === 'function') return format(ts.toDate(), "PPPP 'at' p");
                                            if (ts) {
                                                try { return format(new Date(ts), "PPPP 'at' p"); } catch (e) { return '-'; }
                                            }
                                            return '-';
                                        })()}
                                    </p>
                                </div>
                            </div>

                            <div className="feedback-section">
                                <label>Detailed Ratings Breakdown</label>
                                <div className="ratings-breakdown-box">
                                    <div className="rating-row">
                                        <span className="rating-label">Ease of Use</span>
                                        {selectedFeedback.easeOfUseRating ? <StarRating rating={selectedFeedback.easeOfUseRating} /> : 'N/A'}
                                    </div>
                                    <div className="rating-row">
                                        <span className="rating-label">Data Accuracy</span>
                                        {selectedFeedback.dataAccuracyRating ? <StarRating rating={selectedFeedback.dataAccuracyRating} /> : 'N/A'}
                                    </div>
                                    <div className="rating-row">
                                        <span className="rating-label">App Speed</span>
                                        {selectedFeedback.appSpeedRating ? <StarRating rating={selectedFeedback.appSpeedRating} /> : 'N/A'}
                                    </div>
                                </div>
                            </div>


                            <div className="feedback-section">
                                <label>Area for Improvement</label>
                                <div className="feedback-box warning">
                                    {selectedFeedback.improvementText || selectedFeedback.improvement || 'No comments provided.'}
                                </div>
                            </div>

                            <div className="feedback-section">
                                <label>Additional Comments</label>
                                <div className="feedback-box info">
                                    {selectedFeedback.additionalFeedback || 'No additional comments.'}
                                </div>
                            </div>
                        </div>
                    )}
                </Modal>
            </Layout>

            <style>{`
                .page-header {
                    display: flex;
                    justify-content: space-between;
                    align-items: flex-end;
                    margin-bottom: 2rem;
                }

                .header-title h1 {
                    font-size: 2rem;
                    color: var(--text-main);
                    margin-bottom: 0.25rem;
                }

                .subtitle {
                    color: var(--text-secondary);
                    font-size: 1rem;
                }

                .btn-export {
                    display: flex;
                    align-items: center;
                    gap: 0.5rem;
                    background-color: var(--bg-surface);
                    border: 1px solid var(--border-color);
                    padding: 0.75rem 1.25rem;
                    border-radius: 50px;
                    color: var(--text-main);
                    font-weight: 600;
                    box-shadow: var(--shadow-sm);
                    transition: all 0.2s;
                }

                .btn-export:hover {
                    transform: translateY(-2px);
                    box-shadow: var(--shadow-md);
                    border-color: var(--primary-blue);
                    color: var(--primary-blue);
                }

                /* Stats Cards */
                .feedback-stats {
                    display: grid;
                    grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
                    gap: 1.5rem;
                    margin-bottom: 2rem;
                }

                .stat-card {
                    background: var(--bg-surface);
                    border-radius: 20px;
                    padding: 1.5rem;
                    display: flex;
                    align-items: center;
                    gap: 1.5rem;
                    box-shadow: var(--shadow-sm);
                    transition: transform 0.3s ease;
                    position: relative;
                    overflow: hidden;
                }

                .stat-card:hover {
                    transform: translateY(-5px);
                    box-shadow: var(--shadow-md);
                }

                .stat-card::before {
                    content: '';
                    position: absolute;
                    top: 0;
                    left: 0;
                    width: 100%;
                    height: 4px;
                }

                .blue-gradient::before { background: linear-gradient(90deg, #0080FF, #60A5FA); }
                .orange-gradient::before { background: linear-gradient(90deg, #FFA600, #FCD34D); }
                .green-gradient::before { background: linear-gradient(90deg, #009C46, #4ADE80); }

                .stat-icon-wrapper {
                    width: 60px;
                    height: 60px;
                    border-radius: 16px;
                    display: flex;
                    align-items: center;
                    justify-content: center;
                    background: var(--bg-surface-hover);
                    font-size: 1.75rem;
                }

                .stat-content {
                    flex: 1;
                }

                .stat-value {
                    font-size: 2rem;
                    font-weight: 800;
                    color: var(--text-main);
                    line-height: 1;
                    margin-bottom: 0.25rem;
                }

                .stat-label {
                    color: var(--text-secondary);
                    font-size: 0.875rem;
                    font-weight: 500;
                }

                /* Toolbar */
                .toolbar-container {
                    background: var(--bg-surface);
                    padding: 1rem;
                    border-radius: 16px;
                    box-shadow: var(--shadow-sm);
                    margin-bottom: 1.5rem;
                    display: flex;
                    flex-wrap: wrap;
                    gap: 1rem;
                    align-items: center;
                }

                .search-box-modern {
                    flex: 1;
                    min-width: 250px;
                    position: relative;
                    background: var(--bg-surface-hover);
                    border-radius: 12px;
                    transition: all 0.2s;
                }

                .search-box-modern:focus-within {
                    background: var(--bg-surface);
                    box-shadow: 0 0 0 2px var(--primary-blue);
                }

                .search-box-modern .search-icon {
                    position: absolute;
                    left: 12px;
                    top: 50%;
                    transform: translateY(-50%);
                    color: #94A3B8;
                }

                .search-box-modern input {
                    width: 100%;
                    padding: 0.75rem 0.75rem 0.75rem 2.75rem;
                    border: none;
                    background: transparent;
                    font-size: 0.95rem;
                    color: var(--text-main);
                    outline: none;
                }

                .filters-modern {
                    display: flex;
                    gap: 0.75rem;
                    flex-wrap: wrap;
                }

                .filter-group, .date-filter-modern {
                    display: flex;
                    align-items: center;
                    background: var(--bg-surface-hover);
                    border: 1px solid var(--border-color);
                    border-radius: 10px;
                    padding: 0 0.75rem;
                    height: 48px;
                }

                .filter-group:hover, .date-filter-modern:focus-within {
                    border-color: var(--primary-blue);
                    background: var(--sidebar-hover);
                }

                .filter-icon {
                    color: #94A3B8;
                    margin-right: 0.5rem;
                }

                .filter-group select {
                    background: transparent;
                    border: none;
                    font-size: 0.9rem;
                    color: var(--text-main);
                    font-weight: 500;
                    outline: none;
                    cursor: pointer;
                    padding-right: 1.5rem; /* For custom arrow if needed */
                }

                .date-filter-modern input {
                    background: transparent;
                    border: none;
                    color: var(--text-main);
                    font-family: inherit;
                    font-size: 0.9rem;
                    outline: none;
                    width: 110px;
                }

                .date-separator {
                    color: #94A3B8;
                    margin: 0 0.5rem;
                    font-size: 0.85rem;
                    font-weight: 600;
                }

                /* Table Card */
                .table-card {
                    background: var(--bg-surface);
                    border-radius: 20px;
                    box-shadow: var(--shadow-sm);
                    overflow: hidden;
                    padding: 0.5rem;
                }

                .loading-state {
                    display: flex;
                    align-items: center;
                    justify-content: center;
                    gap: 1rem;
                    padding: 2rem;
                    color: var(--text-secondary);
                }

                /* Modal Details */
                .feedback-detail {
                    padding: 0.5rem;
                }

                .rating-hero {
                    display: flex;
                    flex-direction: column;
                    align-items: center;
                    margin-bottom: 2rem;
                    background: rgba(245, 158, 11, 0.1);
                    padding: 1.5rem;
                    border-radius: 16px;
                    border: 1px solid rgba(245, 158, 11, 0.3);
                }

                .hero-stars {
                    transform: scale(1.5);
                    margin-bottom: 0.5rem;
                }

                .hero-score {
                    font-size: 2.5rem;
                    font-weight: 800;
                    color: #B45309;
                }

                .detail-grid {
                    display: grid;
                    grid-template-columns: 1fr 1fr;
                    gap: 1rem;
                    margin-bottom: 1.5rem;
                }

                .detail-item {
                    background: var(--bg-surface-hover);
                    padding: 1rem;
                    border-radius: 12px;
                }

                .detail-item.full-width {
                    grid-column: span 2;
                }

                .detail-item label {
                    display: block;
                    font-size: 0.75rem;
                    text-transform: uppercase;
                    color: #94A3B8;
                    font-weight: 700;
                    margin-bottom: 0.25rem;
                }

                .detail-value {
                    font-size: 1.1rem;
                    font-weight: 600;
                    color: var(--text-main);
                }

                .feedback-section {
                    margin-bottom: 1.5rem;
                }

                .feedback-section label {
                    display: block;
                    font-size: 0.9rem;
                    font-weight: 700;
                    margin-bottom: 0.5rem;
                    color: var(--text-main);
                }

                .feedback-box {
                    padding: 1.25rem;
                    border-radius: 12px;
                    line-height: 1.6;
                    font-size: 1rem;
                }

                .feedback-box.warning {
                    background-color: rgba(239, 68, 68, 0.1);
                    border: 1px solid rgba(239, 68, 68, 0.3);
                    color: #FCA5A5;
                }

                .feedback-box.info {
                    background-color: rgba(59, 130, 246, 0.1);
                    border: 1px solid rgba(59, 130, 246, 0.3);
                    color: #93C5FD;
                }

                .ratings-breakdown-box {
                    background: var(--bg-surface-hover);
                    padding: 1.25rem;
                    border-radius: 12px;
                    border: 1px solid var(--border-color);
                    display: flex;
                    flex-direction: column;
                    gap: 0.75rem;
                }

                .rating-row {
                    display: flex;
                    justify-content: space-between;
                    align-items: center;
                    border-bottom: 1px dashed #CBD5E1;
                    padding-bottom: 0.5rem;
                }

                .rating-row:last-child {
                    border-bottom: none;
                    padding-bottom: 0;
                }

                .rating-label {
                    font-weight: 600;
                    color: #334155;
                }
            `}</style>
        </>
    );
};

export default Feedback;
