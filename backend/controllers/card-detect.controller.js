import { StatusCodes } from "http-status-codes";
import { apiResponse } from "../helper/api-response.helper.js";
import CardDetect from "../models/card-detect.model.js";
import fileUploadService from "../services/file.upload.service.js";
import Collection from "../models/collection.model.js";
import helper from "../helper/common.helper.js";

// --------------------- CREATE CARD ---------------------
const createCardDetect = async (req, res) => {
  const userId = req.user.id;
  const { cardName, frontImageUrl, backImageUrl, frontDetails, backDetails, priceCheckerDetails, isFavorite = false, storeCollection = [] } = req.body;

  const files = req.files || {};
  let resolvedFrontUrl = null;
  let resolvedBackUrl = null;

  try {
    // Validate: Only one of file or URL for front image
    if (files.frontImageFile && frontImageUrl) {
      return apiResponse({
        res,
        status: false,
        message: "Send either frontImageFile or frontImageUrl, not both",
        statusCode: StatusCodes.BAD_REQUEST,
      });
    }

    // Upload front file if exists
    if (files.frontImageFile?.[0]) {
      resolvedFrontUrl = await fileUploadService.uploadFile(files.frontImageFile[0], "cards");
    } else if (frontImageUrl) {
      resolvedFrontUrl = frontImageUrl;
    }

    // Validate: Only one of file or URL for back image
    if (files.backImageFile && backImageUrl) {
      return apiResponse({
        res,
        status: false,
        message: "Send either backImageFile or backImageUrl, not both",
        statusCode: StatusCodes.BAD_REQUEST,
      });
    }

    // Upload back file if exists
    if (files.backImageFile?.[0]) {
      resolvedBackUrl = await fileUploadService.uploadFile(files.backImageFile[0], "cards");
    } else if (backImageUrl) {
      resolvedBackUrl = backImageUrl;
    }

    // Save to DB
    const newCard = await CardDetect.create({
      userId,
      cardName,
      frontImageUrl: resolvedFrontUrl,
      backImageUrl: resolvedBackUrl,
      frontDetails: frontDetails ? JSON.parse(frontDetails) : {},
      backDetails: backDetails ? JSON.parse(backDetails) : {},
      priceCheckerDetails: priceCheckerDetails ? JSON.parse(priceCheckerDetails) : {},
      isFavorite,
      storeCollection,
    });
    const defaultCollection = await Collection.findOne({ userId, isDefault: true, name: "All" });
    if (defaultCollection) {
      newCard.storeCollection.push({ id: defaultCollection._id, name: defaultCollection.name });
      await newCard.save();
    }

    return apiResponse({
      res,
      status: true,
      message: "Card detected and stored successfully",
      statusCode: StatusCodes.CREATED,
      data: newCard,
    });
  } catch (error) {
    return apiResponse({
      res,
      status: false,
      message: "Error parsing JSON data",
      statusCode: StatusCodes.BAD_REQUEST,
    });
  }
};

// --------------------- GET ALL CARDS -------------------
// const getAllCardDetects = async (req, res) => {
//   const userId = req.user.id;

//   const cards = await CardDetect.find({ userId }).sort({ createdAt: -1 });

//   return apiResponse({
//     res,
//     status: true,
//     message: "Cards fetched successfully",
//     statusCode: StatusCodes.OK,
//     data: cards,
//   });
// };

// const getAllCardDetects = async (req, res) => {
//   try {
//     const userId = req.user.id;
//     const { search, page = 1, limit = 10 } = req.query;

//     const { skip, limit: parsedLimit } = helper.paginationFun({ page, limit });

//     let filter = { userId };

//     if (search) {
//       filter["priceCheckerDetails.name"] = {
//         $regex: search,
//         $options: "i",
//       };
//     }

//     // Step 1: Get total count for pagination
//     const totalItems = await CardDetect.countDocuments(filter);

//     // Step 2: Fetch filtered and paginated data
//     const cards = await CardDetect.find(filter)
//       .sort({ createdAt: -1 })
//       .skip(skip)
//       .limit(parsedLimit);

//     // Step 3: Filter out records where `priceCheckerDetails.name` is missing/null/empty
//     const filteredCards = cards.filter(
//       (card) =>
//         card.priceCheckerDetails &&
//         card.priceCheckerDetails.name &&
//         card.priceCheckerDetails.name.trim() !== ""
//     );

//     const pagination = helper.paginationDetails({
//       page,
//       totalItems,
//       limit: parsedLimit,
//     });

//     return apiResponse({
//       res,
//       status: true,
//       message: "Cards fetched successfully",
//       statusCode: StatusCodes.OK,
//       data: {
//         page: pagination.page,
//         totalPages: pagination.totalPages,
//         totalItems: pagination.totalItems,
//         limit: pagination.limit,
//         data: filteredCards,
//       },
//     });
//   } catch (error) {
//     console.error(error);
//     return apiResponse({
//       res,
//       status: false,
//       message: "Failed to fetch cards",
//       statusCode: StatusCodes.INTERNAL_SERVER_ERROR,
//     });
//   }
// };


const getAllCardDetects = async (req, res) => {
  try {
    const userId = req.user.id;
    const { search, page = 1, limit = 10 } = req.query;

    const { skip, limit: parsedLimit } = helper.paginationFun({ page, limit });

    let filter = { userId };

    if (search) {
      const searchRegex = new RegExp(search, "i");
      filter["$or"] = [
        { "frontDetails.category": { $regex: searchRegex } },
        { "backDetails.category": { $regex: searchRegex } },
        { "frontDetails.centering": { $regex: searchRegex } },
        { "backDetails.centering": { $regex: searchRegex } }
      ];
    }

    const totalItems = await CardDetect.countDocuments(filter);

    const cards = await CardDetect.find(filter)
      .sort({ createdAt: -1 })
      .skip(skip)
      .limit(parsedLimit);

    const filteredCards = cards;

    const pagination = helper.paginationDetails({
      page,
      totalItems,
      limit: parsedLimit,
    });

    return apiResponse({
      res,
      status: true,
      message: "Cards fetched successfully",
      statusCode: StatusCodes.OK,
      data: {
        page: pagination.page,
        totalPages: pagination.totalPages,
        totalItems: pagination.totalItems,
        limit: pagination.limit,
        data: filteredCards,
      },
    });
  } catch (error) {
    console.error(error);
    return apiResponse({
      res,
      status: false,
      message: "Failed to fetch cards",
      statusCode: StatusCodes.INTERNAL_SERVER_ERROR,
    });
  }
};


// --------------------- GET SINGLE CARD -----------------
const getCardDetectById = async (req, res) => {
  const { id } = req.params;
  const userId = req.user.id;

  const card = await CardDetect.findOne({ _id: id, userId });

  if (!card) {
    return apiResponse({
      res,
      status: false,
      message: "Card not found",
      statusCode: StatusCodes.NOT_FOUND,
    });
  }

  return apiResponse({
    res,
    status: true,
    message: "Card fetched successfully",
    statusCode: StatusCodes.OK,
    data: card,
  });
};

// --------------------- UPDATE CARD ---------------------
const updateCardDetect = async (req, res) => {
  const userId = req.user.id;
  const { id } = req.params;
  const {
    cardName,
    frontImageUrl,
    backImageUrl,
    frontDetails,
    backDetails,
    priceCheckerDetails,
    isFavorite,
    storeCollection,
  } = req.body;

  const files = req.files || {};
  const card = await CardDetect.findOne({ _id: id, userId });

  if (!card) {
    return apiResponse({
      res,
      status: false,
      message: "Card not found",
      statusCode: StatusCodes.NOT_FOUND,
    });
  }

  // FRONT IMAGE
  if (files.frontImageFile?.[0]) {
    card.frontImageUrl = await fileUploadService.uploadFile(files.frontImageFile[0], "cards");
  } else if (frontImageUrl) {
    card.frontImageUrl = frontImageUrl;
  }

  // BACK IMAGE
  if (files.backImageFile?.[0]) {
    card.backImageUrl = await fileUploadService.uploadFile(files.backImageFile[0], "cards");
  } else if (backImageUrl) {
    card.backImageUrl = backImageUrl;
  }

  if (cardName) card.cardName = cardName;
  if (frontDetails) card.frontDetails = JSON.parse(frontDetails);
  if (backDetails) card.backDetails = JSON.parse(backDetails);
  if (priceCheckerDetails) card.priceCheckerDetails = JSON.parse(priceCheckerDetails);
  if (typeof isFavorite !== "undefined") card.isFavorite = isFavorite;
  if (storeCollection) card.storeCollection = storeCollection;

  await card.save();

  return apiResponse({
    res,
    status: true,
    message: "Card updated successfully",
    statusCode: StatusCodes.OK,
    data: card,
  });
};

// --------------------- DELETE CARD ---------------------
const deleteCardDetect = async (req, res) => {
  const userId = req.user.id;
  const { id } = req.params;

  const card = await CardDetect.findOne({ _id: id, userId });

  if (!card) {
    return apiResponse({
      res,
      status: false,
      message: "Card not found",
      statusCode: StatusCodes.NOT_FOUND,
    });
  }

  await card.deleteOne();

  return apiResponse({
    res,
    status: true,
    message: "Card deleted successfully",
    statusCode: StatusCodes.OK,
  });
};

// --------------------- TOGGLE FAVORITE STATUS ----------
const toggleFavoriteStatus = async (req, res) => {
  const userId = req.user.id;
  const { id } = req.params;

  const card = await CardDetect.findOne({ _id: id, userId });

  if (!card) {
    return apiResponse({
      res,
      status: false,
      message: "Card not found",
      statusCode: StatusCodes.NOT_FOUND,
    });
  }

  card.isFavorite = !card.isFavorite;
  await card.save();

  return apiResponse({
    res,
    status: true,
    message: `Card marked as ${card.isFavorite ? "favorite" : "not favorite"}`,
    statusCode: StatusCodes.OK,
    data: { id: card._id, isFavorite: card.isFavorite },
  });
};

// --------------------- GET FAVORITE CARDS --------------
const getFavoriteCards = async (req, res) => {
  const userId = req.user.id;

  const favoriteCards = await CardDetect.find({ userId, isFavorite: true }).sort({ createdAt: -1 });

  return apiResponse({
    res,
    status: true,
    message: "Favorite cards fetched successfully",
    statusCode: StatusCodes.OK,
    data: favoriteCards,
  });
};

// --------------------- ADD CARD TO COLLECTION ----------
const addCardToCollection = async (req, res) => {
  const userId = req.user.id;
  const { cardId, collectionId } = req.body;

  const card = await CardDetect.findOne({ _id: cardId, userId });
  const collection = await Collection.findOne({ _id: collectionId, userId });

  if (!card || !collection) {
    return apiResponse({
      res,
      status: false,
      message: "Invalid card or collection",
      statusCode: StatusCodes.BAD_REQUEST,
    });
  }

  // Check if already added
  const alreadyExists = card.storeCollection.some(c => c.id.toString() === collectionId);
  if (!alreadyExists) {
    card.storeCollection.push({ id: collection._id, name: collection.name });
    await card.save();
  }

  return apiResponse({
    res,
    status: true,
    message: "Card added to collection successfully",
    statusCode: StatusCodes.OK,
    data: card,
  });
};

// --------------------- GET CARDS BY COLLECTION ---------
const getCardsByCollection = async (req, res) => {
  const userId = req.user.id;
  const { collectionId } = req.params;

  const cards = await CardDetect.find({ userId, storeCollection: { $elemMatch: { id: collectionId } } }).sort({ createdAt: -1 });

  return apiResponse({
    res,
    status: true,
    message: "Cards fetched for collection",
    statusCode: StatusCodes.OK,
    data: cards,
  });
};

// --------------------- REMOVE CARD BY COLLECTION ---------
const removeCardFromCollection = async (req, res) => {
  const userId = req.user.id;
  const { cardId, collectionId } = req.body;

  try {
    const card = await CardDetect.findOne({ _id: cardId, userId });

    if (!card) {
      return apiResponse({
        res,
        status: false,
        message: "Card not found",
        statusCode: StatusCodes.NOT_FOUND,
      });
    }

    // Filter out the collection to be removed
    const originalLength = card.storeCollection.length;
    card.storeCollection = card.storeCollection.filter((c) => c.id.toString() !== collectionId);

    // Check if any change happened
    if (card.storeCollection.length === originalLength) {
      return apiResponse({
        res,
        status: false,
        message: "Collection not found in card",
        statusCode: StatusCodes.BAD_REQUEST,
      });
    }

    await card.save();

    return apiResponse({
      res,
      status: true,
      message: "Card removed from collection successfully",
      statusCode: StatusCodes.OK,
      data: card,
    });
  } catch (error) {
    return apiResponse({
      res,
      status: false,
      message: "Error while removing card from collection",
      statusCode: StatusCodes.INTERNAL_SERVER_ERROR,
    });
  }
};

// --------------------- GLOBAL SEARCH -------------------
const globalSearch = async (req, res) => {
  try {
    const { search, page = 1, limit = 10 } = req.query;

    const { skip, limit: parsedLimit } = helper.paginationFun({ page, limit });

    let filter = {};

    if (search) {
      const searchRegex = new RegExp(search, "i");

      // Build an $or filter that searches in category and centering fields of front/back details.
      filter["$or"] = [
        { "frontDetails.category": { $regex: searchRegex } },
        { "backDetails.category": { $regex: searchRegex } },
        { "frontDetails.centering": { $regex: searchRegex } },
        { "backDetails.centering": { $regex: searchRegex } }
      ];
    }

    const totalItems = await CardDetect.countDocuments(filter);

    const cards = await CardDetect.find(filter)
      .sort({ createdAt: -1 })
      .skip(skip)
      .limit(parsedLimit);

    const filteredCards = cards.filter(
      (card) =>
        card.priceCheckerDetails &&
        card.priceCheckerDetails.name &&
        card.priceCheckerDetails.name.trim() !== ""
    );

    const pagination = helper.paginationDetails({
      page,
      totalItems,
      limit: parsedLimit,
    });

    return apiResponse({
      res,
      status: true,
      message: "Global cards fetched successfully",
      statusCode: StatusCodes.OK,
      data: {
        page: pagination.page,
        totalPages: pagination.totalPages,
        totalItems: pagination.totalItems,
        limit: pagination.limit,
        data: filteredCards,
      },
    });
  } catch (error) {
    console.error(error);
    return apiResponse({
      res,
      status: false,
      message: "Failed to fetch global cards",
      statusCode: StatusCodes.INTERNAL_SERVER_ERROR,
    });
  }
};



// ---- CCG additions ------------------------------------------------------

const toNumber = (value) => {
  const n = parseFloat(String(value ?? "").replace(/[^0-9.]/g, ""));
  return Number.isFinite(n) ? n : 0;
};

const gradeOf = (card) => {
  const n = parseFloat(String(card?.frontDetails?.ai_Grade ?? "").trim());
  return Number.isFinite(n) ? n : null;
};

const priceForGrade = (prices = {}, grade) => {
  if (grade === null) return toNumber(prices.ungraded_price);
  if (grade >= 10) return toNumber(prices.psa10_price);
  if (grade >= 9.5) return toNumber(prices["grade9.5_price"]);
  if (grade >= 9) return toNumber(prices.grade9_price);
  if (grade >= 8) return toNumber(prices.grade8_price);
  if (grade >= 7) return toNumber(prices.grade7_price);
  return toNumber(prices.ungraded_price);
};

// GET /card-detect/stats — totals for the Collection header: card count,
// favourites, grade mix and an estimated value from saved price data.
const getCollectionStats = async (req, res) => {
  try {
    const userId = req.user.id;
    const cards = await CardDetect.find({ userId })
      .select("frontDetails priceCheckerDetails isFavorite")
      .lean();
    const gradeMix = { "10": 0, "9": 0, "8": 0, "7_or_less": 0, unknown: 0 };
    let estimatedValue = 0;
    let favorites = 0;
    for (const card of cards) {
      const grade = gradeOf(card);
      if (grade === null) gradeMix.unknown += 1;
      else if (grade >= 10) gradeMix["10"] += 1;
      else if (grade >= 9) gradeMix["9"] += 1;
      else if (grade >= 8) gradeMix["8"] += 1;
      else gradeMix["7_or_less"] += 1;
      estimatedValue += priceForGrade(card.priceCheckerDetails, grade);
      if (card.isFavorite) favorites += 1;
    }
    return apiResponse({
      res,
      status: true,
      message: "Collection stats",
      statusCode: StatusCodes.OK,
      data: {
        totalCards: cards.length,
        favorites,
        gradeMix,
        estimatedValue: Math.round(estimatedValue * 100) / 100,
      },
    });
  } catch (error) {
    return apiResponse({ res, status: false, message: "Could not load stats", statusCode: StatusCodes.INTERNAL_SERVER_ERROR });
  }
};

// GET /card-detect/usage — scans saved this calendar month (for a free-scan limit).
const getScanUsage = async (req, res) => {
  try {
    const userId = req.user.id;
    const now = new Date();
    const monthStart = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), 1));
    const scansThisMonth = await CardDetect.countDocuments({ userId, createdAt: { $gte: monthStart } });
    return apiResponse({
      res,
      status: true,
      message: "Scan usage",
      statusCode: StatusCodes.OK,
      data: { scansThisMonth, monthStart },
    });
  } catch (error) {
    return apiResponse({ res, status: false, message: "Could not load usage", statusCode: StatusCodes.INTERNAL_SERVER_ERROR });
  }
};

export default {
  createCardDetect,
  getAllCardDetects,
  getCardDetectById,
  updateCardDetect,
  deleteCardDetect,
  toggleFavoriteStatus,
  getFavoriteCards,
  addCardToCollection,
  getCardsByCollection,
  removeCardFromCollection,
  globalSearch,
  getCollectionStats,
  getScanUsage
};
