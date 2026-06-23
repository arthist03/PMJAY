import { useState, useEffect } from 'react';
import { collection, query, orderBy, onSnapshot, addDoc, updateDoc, deleteDoc, doc, Timestamp } from 'firebase/firestore';
import { Newspaper, Plus, Edit2, Trash2, X, ExternalLink, Image as ImageIcon } from 'lucide-react';
import { toast } from 'react-hot-toast';
import Layout from '../components/Layout';
import { db } from '../firebase';

const Newsletters = () => {
  const [newsletters, setNewsletters] = useState([]);
  const [loading, setLoading] = useState(true);
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingId, setEditingId] = useState(null);
  
  // Form State
  const [formData, setFormData] = useState({
    title: '',
    summary: '',
    imageUrl: '',
    readMoreLink: '',
    category: 'indian',
    isActive: true
  });

  useEffect(() => {
    const q = query(collection(db, 'newsletters'), orderBy('createdAt', 'desc'));
    const unsub = onSnapshot(q, (snap) => {
      const docs = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
      setNewsletters(docs);
      setLoading(false);
    }, (error) => {
      console.error("Error fetching newsletters:", error);
      toast.error("Failed to load newsletters");
      setLoading(false);
    });
    return () => unsub();
  }, []);

  const handleOpenModal = (newsletter = null) => {
    if (newsletter) {
      setFormData({
        title: newsletter.title || '',
        summary: newsletter.summary || '',
        imageUrl: newsletter.imageUrl || '',
        readMoreLink: newsletter.readMoreLink || '',
        category: newsletter.category || 'indian',
        isActive: newsletter.isActive !== false
      });
      setEditingId(newsletter.id);
    } else {
      setFormData({ title: '', summary: '', imageUrl: '', readMoreLink: '', category: 'indian', isActive: true });
      setEditingId(null);
    }
    setIsModalOpen(true);
  };

  const handleCloseModal = () => {
    setIsModalOpen(false);
    setEditingId(null);
  };

  const handleChange = (e) => {
    const { name, value, type, checked } = e.target;
    setFormData(prev => ({
      ...prev,
      [name]: type === 'checkbox' ? checked : value
    }));
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!formData.title || !formData.summary || !formData.imageUrl) {
      toast.error('Title, Summary, and Image URL are required');
      return;
    }

    try {
      if (editingId) {
        const ref = doc(db, 'newsletters', editingId);
        await updateDoc(ref, {
          ...formData,
          updatedAt: Timestamp.now()
        });
        toast.success('Newsletter updated successfully');
      } else {
        await addDoc(collection(db, 'newsletters'), {
          ...formData,
          createdAt: Timestamp.now(),
          updatedAt: Timestamp.now()
        });
        toast.success('Newsletter created successfully');
      }
      handleCloseModal();
    } catch (error) {
      console.error("Error saving newsletter:", error);
      toast.error('Failed to save newsletter');
    }
  };

  const handleDelete = async (id) => {
    if (window.confirm('Are you sure you want to delete this newsletter?')) {
      try {
        await deleteDoc(doc(db, 'newsletters', id));
        toast.success('Newsletter deleted');
      } catch (error) {
        console.error("Error deleting newsletter:", error);
        toast.error('Failed to delete newsletter');
      }
    }
  };

  const formatDate = (ts) => {
    if (!ts) return '-';
    const date = ts.toDate ? ts.toDate() : new Date(ts.seconds * 1000);
    return new Intl.DateTimeFormat('en-US', { month: 'short', day: 'numeric', year: 'numeric' }).format(date);
  };

  return (
    <Layout>
      <div className="nl-header">
        <div>
          <h1>Newsletters</h1>
          <p style={{ color: 'var(--text-secondary)', marginTop: 4 }}>Manage Inshorts-style news content for apps</p>
        </div>
        <button className="nl-primary-btn" onClick={() => handleOpenModal()}>
          <Plus size={18} />
          <span>Add Newsletter</span>
        </button>
      </div>

      {loading ? (
        <div style={{ padding: '2rem', textAlign: 'center', color: 'var(--text-secondary)' }}>
          <p>Loading newsletters...</p>
        </div>
      ) : newsletters.length === 0 ? (
        <div className="nl-empty-state">
          <Newspaper size={48} style={{ opacity: 0.3, marginBottom: 16 }} />
          <h3>No newsletters yet</h3>
          <p>Click "Add Newsletter" to create your first premium news card.</p>
        </div>
      ) : (
        <div className="nl-table-container">
          <table className="nl-table">
            <thead>
              <tr>
                <th style={{ width: '80px' }}>Image</th>
                <th>Newsletter Content</th>
                <th style={{ width: '120px' }}>Section</th>
                <th style={{ width: '100px' }}>Status</th>
                <th style={{ width: '120px' }}>Date</th>
                <th style={{ width: '140px', textAlign: 'right' }}>Actions</th>
              </tr>
            </thead>
            <tbody>
              {newsletters.map(item => (
                <tr key={item.id} className={!item.isActive ? 'inactive' : ''}>
                  <td>
                    <div className="nl-table-img-wrapper">
                      {item.imageUrl ? (
                        <img src={item.imageUrl} alt="thumbnail" className="nl-table-img" />
                      ) : (
                        <div className="nl-table-img-placeholder"><ImageIcon size={20} /></div>
                      )}
                    </div>
                  </td>
                  <td>
                    <div className="nl-table-title">{item.title}</div>
                    <div className="nl-table-summary">{item.summary}</div>
                  </td>
                  <td>
                    <span className={`nl-category-tag ${item.category || 'indian'}`}>
                      {item.category === 'indian' ? 'Indian' :
                       item.category === 'global' ? 'Global' :
                       item.category === 'tip' ? 'Tips' :
                       item.category === 'startup' ? 'Startups' : (item.category || 'Indian')}
                    </span>
                  </td>
                  <td>
                    <span className={`nl-badge ${item.isActive ? 'active' : 'draft'}`}>
                      {item.isActive ? 'Active' : 'Draft'}
                    </span>
                  </td>
                  <td>
                    <span className="nl-date">{formatDate(item.createdAt)}</span>
                  </td>
                  <td>
                    <div className="nl-table-actions">
                      {item.readMoreLink && (
                        <a href={item.readMoreLink} target="_blank" rel="noopener noreferrer" className="nl-action-btn link" title="Open Link">
                          <ExternalLink size={16} />
                        </a>
                      )}
                      <button onClick={() => handleOpenModal(item)} className="nl-action-btn edit" title="Edit">
                        <Edit2 size={16} />
                      </button>
                      <button onClick={() => handleDelete(item.id)} className="nl-action-btn delete" title="Delete">
                        <Trash2 size={16} />
                      </button>
                    </div>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      {/* Modal */}
      {isModalOpen && (
        <div className="nl-modal-overlay" onClick={handleCloseModal}>
          <div className="nl-modal-content" onClick={e => e.stopPropagation()}>
            <div className="nl-modal-header">
              <h2>{editingId ? 'Edit Newsletter' : 'Add Newsletter'}</h2>
              <button className="nl-icon-btn" onClick={handleCloseModal}><X size={20} /></button>
            </div>
            <form onSubmit={handleSubmit} className="nl-form">
              <div className="nl-form-group">
                <label>Title *</label>
                <input 
                  type="text" 
                  name="title" 
                  value={formData.title} 
                  onChange={handleChange} 
                  placeholder="e.g. New Scheme Launched" 
                  required 
                />
              </div>
              
              <div className="nl-form-group">
                <label>Image URL * (Required for full-screen UI)</label>
                <input 
                  type="url" 
                  name="imageUrl" 
                  value={formData.imageUrl} 
                  onChange={handleChange} 
                  placeholder="https://example.com/image.jpg" 
                  required 
                />
                {formData.imageUrl && (
                  <div className="nl-img-preview">
                    <img src={formData.imageUrl} alt="Preview" onError={(e) => e.target.style.display='none'} />
                  </div>
                )}
              </div>

              <div className="nl-form-group">
                <label>Summary * (Short text for the card)</label>
                <textarea 
                  name="summary" 
                  value={formData.summary} 
                  onChange={handleChange} 
                  placeholder="A brief summary of the news..." 
                  rows="4"
                  required 
                />
              </div>

              <div className="nl-form-group">
                <label>Read More Link (Optional)</label>
                <input 
                  type="url" 
                  name="readMoreLink" 
                  value={formData.readMoreLink} 
                  onChange={handleChange} 
                  placeholder="https://example.com/full-article" 
                />
              </div>

              <div className="nl-form-group">
                <label>Section / Category *</label>
                <select 
                  name="category" 
                  value={formData.category || 'indian'} 
                  onChange={handleChange}
                  required
                >
                  <option value="indian">Indian Healthcare</option>
                  <option value="global">Global Healthcare</option>
                  <option value="tip">Health Tips</option>
                  <option value="startup">Startups & Research</option>
                </select>
              </div>

              <div className="nl-form-group nl-checkbox-group">
                <label className="nl-checkbox-label">
                  <input 
                    type="checkbox" 
                    name="isActive" 
                    checked={formData.isActive} 
                    onChange={handleChange} 
                  />
                  <span>Active (Visible in apps)</span>
                </label>
              </div>

              <div className="nl-modal-footer">
                <button type="button" className="nl-secondary-btn" onClick={handleCloseModal}>Cancel</button>
                <button type="submit" className="nl-primary-btn">{editingId ? 'Save Changes' : 'Create Newsletter'}</button>
              </div>
            </form>
          </div>
        </div>
      )}

      <style>{`
        .nl-header {
          display: flex; justify-content: space-between; align-items: center; margin-bottom: 2rem; flex-wrap: wrap; gap: 1rem;
        }
        .nl-header h1 { font-size: 1.5rem; margin: 0; }
        .nl-primary-btn {
          display: flex; align-items: center; gap: 0.5rem; background: var(--primary-blue); color: white;
          padding: 0.6rem 1.2rem; border-radius: 8px; border: none; font-weight: 600; cursor: pointer; transition: background 0.2s;
        }
        .nl-primary-btn:hover { background: #0056b3; }
        .nl-secondary-btn {
          padding: 0.6rem 1.2rem; border-radius: 8px; border: 1px solid var(--border-color); background: transparent;
          color: var(--text-main); font-weight: 600; cursor: pointer; transition: background 0.2s;
        }
        .nl-secondary-btn:hover { background: var(--sidebar-hover); }

        .nl-table-container {
          background: var(--bg-surface);
          border: 1px solid var(--border-color);
          border-radius: 12px;
          overflow: auto;
        }
        .nl-table {
          width: 100%;
          border-collapse: collapse;
          text-align: left;
        }
        .nl-table th {
          padding: 1rem;
          background: var(--sidebar-hover);
          color: var(--text-secondary);
          font-weight: 600;
          font-size: 0.85rem;
          border-bottom: 1px solid var(--border-color);
        }
        .nl-table td {
          padding: 1rem;
          border-bottom: 1px solid var(--border-color);
          vertical-align: top;
        }
        .nl-table tr:last-child td {
          border-bottom: none;
        }
        .nl-table tr:hover td {
          background: rgba(255, 255, 255, 0.02);
        }
        .nl-table tr.inactive td {
          opacity: 0.6;
        }
        
        .nl-table-img-wrapper {
          width: 60px;
          height: 60px;
          border-radius: 8px;
          overflow: hidden;
          background: #1e293b;
          border: 1px solid var(--border-color);
        }
        .nl-table-img {
          width: 100%;
          height: 100%;
          object-fit: cover;
        }
        .nl-table-img-placeholder {
          width: 100%;
          height: 100%;
          display: flex;
          align-items: center;
          justify-content: center;
          color: #475569;
        }
        
        .nl-table-title {
          font-size: 1.05rem;
          font-weight: 700;
          color: var(--text-main);
          margin-bottom: 0.25rem;
        }
        .nl-table-summary {
          font-size: 0.85rem;
          color: var(--text-secondary);
          display: -webkit-box;
          -webkit-line-clamp: 2;
          -webkit-box-orient: vertical;
          overflow: hidden;
        }
        
        .nl-badge { padding: 4px 8px; border-radius: 4px; font-size: 0.7rem; font-weight: 700; text-transform: uppercase; display: inline-block; }
        .nl-badge.active { background: rgba(16, 185, 129, 0.2); color: #10b981; border: 1px solid rgba(16, 185, 129, 0.3); }
        .nl-badge.draft { background: rgba(100, 116, 139, 0.2); color: #94a3b8; border: 1px solid rgba(100, 116, 139, 0.3); }
        
        .nl-date { font-size: 0.85rem; color: var(--text-secondary); white-space: nowrap; }

        .nl-table-actions { display: flex; gap: 0.5rem; justify-content: flex-end; }
        .nl-action-btn { background: var(--sidebar-hover); border: none; padding: 8px; border-radius: 6px; color: var(--text-secondary); cursor: pointer; transition: all 0.2s; display: inline-flex; align-items: center; justify-content: center; }
        .nl-action-btn:hover { background: var(--text-main); color: var(--bg-main); }
        .nl-action-btn.delete:hover { background: rgba(239, 68, 68, 0.1); color: #ef4444; border: 1px solid rgba(239, 68, 68, 0.2); }
        .nl-action-btn.link:hover { background: rgba(59, 130, 246, 0.1); color: #3b82f6; border: 1px solid rgba(59, 130, 246, 0.2); }

        .nl-empty-state { padding: 4rem 2rem; text-align: center; background: var(--bg-surface); border: 1px dashed var(--border-color); border-radius: 12px; }
        .nl-empty-state h3 { margin: 0 0 0.5rem; font-size: 1.2rem; }
        .nl-empty-state p { color: var(--text-secondary); margin: 0; }

        /* Modal Styles */
        .nl-modal-overlay { position: fixed; top: 0; left: 0; right: 0; bottom: 0; background: rgba(0,0,0,0.7); backdrop-filter: blur(4px); display: flex; align-items: center; justify-content: center; z-index: 1000; padding: 1rem; }
        .nl-modal-content { background: var(--bg-surface); width: 100%; max-width: 600px; border-radius: 16px; border: 1px solid var(--border-color); box-shadow: 0 20px 40px rgba(0,0,0,0.3); max-height: 90vh; overflow-y: auto; }
        .nl-modal-header { padding: 1.5rem; border-bottom: 1px solid var(--border-color); display: flex; justify-content: space-between; align-items: center; position: sticky; top: 0; background: var(--bg-surface); z-index: 10; }
        .nl-modal-header h2 { margin: 0; font-size: 1.25rem; }
        .nl-icon-btn { background: transparent; border: none; color: var(--text-secondary); cursor: pointer; padding: 4px; border-radius: 4px; }
        .nl-icon-btn:hover { background: var(--sidebar-hover); color: var(--text-main); }
        
        .nl-form { padding: 1.5rem; display: flex; flex-direction: column; gap: 1.2rem; }
        .nl-form-group { display: flex; flex-direction: column; gap: 0.5rem; }
        .nl-form-group label { font-size: 0.85rem; font-weight: 600; color: var(--text-secondary); }
        .nl-form-group input[type="text"], .nl-form-group input[type="url"], .nl-form-group textarea, .nl-form-group select {
          padding: 0.75rem; border-radius: 8px; border: 1px solid var(--border-color); background: var(--bg-main); color: var(--text-main); font-family: inherit; font-size: 0.95rem; transition: border-color 0.2s;
        }
        .nl-form-group input:focus, .nl-form-group textarea:focus, .nl-form-group select:focus { outline: none; border-color: var(--primary-blue); box-shadow: 0 0 0 2px rgba(37,99,235,0.2); }
        .nl-form-group textarea { resize: vertical; min-height: 100px; }
        
        .nl-img-preview { margin-top: 0.5rem; height: 120px; border-radius: 8px; overflow: hidden; border: 1px solid var(--border-color); }
        .nl-img-preview img { width: 100%; height: 100%; object-fit: cover; }
        
        .nl-checkbox-group { flex-direction: row; align-items: center; margin-top: 0.5rem; }
        .nl-checkbox-label { display: flex; align-items: center; gap: 0.5rem; cursor: pointer; color: var(--text-main) !important; font-size: 0.95rem !important; }
        .nl-checkbox-label input { width: 18px; height: 18px; cursor: pointer; }
        
        .nl-category-tag { padding: 4px 8px; border-radius: 4px; font-size: 0.7rem; font-weight: 700; text-transform: uppercase; display: inline-block; text-align: center; }
        .nl-category-tag.indian { background: rgba(255, 159, 10, 0.15); color: #ff9f0a; border: 1px solid rgba(255, 159, 10, 0.25); }
        .nl-category-tag.global { background: rgba(10, 132, 255, 0.15); color: #0a84ff; border: 1px solid rgba(10, 132, 255, 0.25); }
        .nl-category-tag.tip { background: rgba(48, 209, 88, 0.15); color: #30d158; border: 1px solid rgba(48, 209, 88, 0.25); }
        .nl-category-tag.startup { background: rgba(191, 90, 242, 0.15); color: #bf5af2; border: 1px solid rgba(191, 90, 242, 0.25); }
        
        .nl-modal-footer { margin-top: 1rem; padding-top: 1.5rem; border-top: 1px solid var(--border-color); display: flex; justify-content: flex-end; gap: 1rem; }
      `}</style>
    </Layout>
  );
};

export default Newsletters;
