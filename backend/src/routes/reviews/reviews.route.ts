import { Router, RequestHandler } from "express";
import reviewsController from "../../controllers/reviews/reviews.controller";
import { authenticate } from "../../config/middleware/auth.middleware";

const router = Router();

// CREATE review (customer, setelah commission completed)
router.post("/commissions/:commissionId", authenticate, reviewsController.createReview as RequestHandler);

// GET reviews by artist id (public) — tampil di profil artist
router.get("/artists/:artistId", reviewsController.getReviewsByArtist as RequestHandler);

// GET reviews by service id (public) — calon pembeli lihat sebelum order
router.get("/services/:serviceId", reviewsController.getReviewsByService as RequestHandler);

export default router;
