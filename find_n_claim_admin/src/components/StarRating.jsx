import { Star, StarHalf } from 'lucide-react';
import '../styles/global.css';

const StarRating = ({ rating, max = 5, size = 16 }) => {
    return (
        <div className="star-rating">
            {[...Array(max)].map((_, index) => {
                const val = index + 1;
                const isFull = rating >= val;
                const isHalf = rating >= val - 0.5 && rating < val;

                return (
                    <span key={index} style={{ color: '#FFA600', display: 'inline-flex' }}>
                        {isFull ? (
                            <Star size={size} fill="#FFA600" />
                        ) : isHalf ? (
                            <div style={{ position: 'relative' }}>
                                <Star size={size} color="#FFA600" />
                                <div style={{ position: 'absolute', top: 0, left: 0, overflow: 'hidden', width: '50%' }}>
                                    <Star size={size} fill="#FFA600" stroke="none" />
                                </div>
                            </div>
                            // Lucide doesn't have StarHalf fill easily without complex SVG, simpler to use filled Star for integer ratings or allow simple outlined for empty
                            // Let's simplify: if we want precise half stars, we might need custom SVG or FontAwesome. 
                            // For now, let's just use Star filled vs Star outline.
                            // Actually, let's just use full stars for >= value and outline for < value.
                            // If the user REALLY wants half stars we can improvise, but standard requirement was 1-5 stars.
                        ) : (
                            <Star size={size} color="#E2E8F0" fill="none" />
                        )}
                    </span>
                );
            })}
            <style>{`
        .star-rating {
          display: flex;
          gap: 2px;
        }
      `}</style>
        </div>
    );
};

// Simplified version handling integer stars mainly, or just full/empty
const SimpleStarRating = ({ rating, max = 5, size = 16 }) => {
    return (
        <div className="star-rating">
            {[...Array(max)].map((_, i) => (
                <Star
                    key={i}
                    size={size}
                    fill={i < Math.round(rating) ? "#FFA600" : "none"}
                    color={i < Math.round(rating) ? "#FFA600" : "#CBD5E1"} // Gray for empty
                />
            ))}
            <style>{`
                .star-rating {
                  display: flex;
                  gap: 2px;
                }
              `}</style>
        </div>
    );
};

export default SimpleStarRating;
